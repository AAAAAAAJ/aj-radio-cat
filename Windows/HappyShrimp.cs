using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using Json = System.Collections.Generic.Dictionary<string,object>;

namespace RadioCat
{
    internal sealed class HappyShrimp
    {
        public const string Model = "happyshrimp-2.0";
        readonly Func<string[], Json> call;
        public HappyShrimp(Func<string[],Json> run) { call=run; }
        public static HappyShrimp Find()
        {
            var dirs = new [] {Environment.GetEnvironmentVariable("HS_INSTALL_DIR"),
                Environment.GetEnvironmentVariable("PATH", EnvironmentVariableTarget.User),
                Environment.GetEnvironmentVariable("PATH", EnvironmentVariableTarget.Machine),
                Environment.GetEnvironmentVariable("PATH")};
            foreach (string dir in String.Join(";",dirs).Split(';'))
            {
                string folder = Environment.ExpandEnvironmentVariables(dir.Trim(' ','"'));
                if (!Regex.IsMatch(folder,@"^[A-Za-z]:[\\/]")) continue;
                var exe = Path.Combine(folder,"happyshrimp.exe");
                if (File.Exists(exe)) return new HappyShrimp(args => Run(exe,args));
            }
            return null;
        }
        // Pass Unicode text as one Windows argv entry without cmd.exe or PowerShell.
        internal static string Escape(string text)
        {
            var b = new StringBuilder("\"");
            int slashes = 0;
            foreach (char ch in text)
            {
                if (ch=='\\') { slashes++; continue; }
                b.Append('\\',ch=='"' ? slashes*2+1 : slashes).Append(ch);
                slashes = 0;
            }
            return b.Append('\\',2*slashes).Append('"').ToString();
        }
        private static Json Run(string exe,string[] args)
        {
            var start = new ProcessStartInfo(exe,String.Join(" ",args.Select(Escape))+" --region cn --json")
            {
                UseShellExecute=false, RedirectStandardOutput=true, RedirectStandardError=true,
                RedirectStandardInput=true, CreateNoWindow=true, StandardOutputEncoding=Encoding.UTF8,
                WorkingDirectory=Path.GetDirectoryName(exe)
            };
            using (var p=Process.Start(start))
            {
                p.StandardInput.Close();
                var text = p.StandardOutput.ReadToEndAsync();
                var errors = p.StandardError.ReadToEndAsync();
                if (!p.WaitForExit(args.First()=="task" ? 550000:180000))
                {
                    try { p.Kill(); } catch (InvalidOperationException) {}
                    throw new TimeoutException("等待超时，先核对原任务。");
                }
                Task.WaitAll(text,errors);
                Json record;
                try { record = new JavaScriptSerializer().Deserialize<Json>(text.Result); }
                catch { throw new IOException("无法解析 CLI 返回内容，请核对版本。"); }
                if (record!=null && p.ExitCode==0 && Equals(record["ok"],true) && record["result"] is Json result) return result;
                var error = record!=null && record.TryGetValue("error",out var raw) ? raw as Json : null;
                switch (Read(error,"code"))
                {
                    case "AUTH_REQUIRED": throw new IOException("请执行 happyshrimp login --region cn 并在浏览器登录。");
                    case "MEMBERSHIP_REQUIRED": throw new IOException("请核对国内站 Standard 或 Pro 会员的 CLI 权限。");
                    case "INSUFFICIENT_CREDITS": throw new IOException("请在国内站检查积分余额。");
                    default: throw new IOException("HappyShrimp 请求未完成，请核对网络、账号及官网任务记录。");
                }
            }
        }
        static string Read(Json obj,string key) => obj!=null && obj.TryGetValue(key,out var v) ? Convert.ToString(v,CultureInfo.InvariantCulture) : "";
        static IEnumerable<Json> Rows(Json obj,string key) => obj.TryGetValue(key,out var v) && v is IEnumerable items ? items.OfType<Json>() : Enumerable.Empty<Json>();
        static string[] Args(string prompt) => new[]{"--model",Model,"--count","1","--prompt",prompt};
        public int Quote(string prompt)
        {
            call(new[]{"whoami"});
            var limits=call(new[]{"limits"});
            if (!limits.TryGetValue("cliGenerationAllowed",out var enabled) || !Equals(enabled,true)) throw new IOException("请先核对国内站会员和 CLI 权限。");
            if (!Rows(call(new[]{"models","--available"}),"models").Any(m=>Read(m,"name")==Model)) throw new IOException("当前无法使用 "+Model);
            var q=call(new[]{"quote"}.Concat(Args(prompt)).ToArray());
            if (!int.TryParse(Read(q,"price"),NumberStyles.None,CultureInfo.InvariantCulture,out int total)) throw new IOException("未取得有效报价。");
            return total;
        }
        public string Submit(string prompt,int total)
        {
            var r=call(new[]{"generate"}.Concat(Args(prompt)).Concat(new[]{"--yes","--max-credits",total.ToString(CultureInfo.InvariantCulture)}).ToArray());
            string id=Read(r,"generationId");
            if (String.IsNullOrEmpty(id)) throw new IOException("未取得任务编号，请先核对生成历史。");
            return id;
        }
        string Download(string id,string fmt,string folder)
        {
            var result=call(new[]{"download",id,"--format",fmt,"--output-dir",folder});
            foreach (Json file in Rows(result,"files"))
            {
                string path = Read(file,"path");
                if (Read(file,"status")=="FAILED" || Read(file,"status")=="ERROR" || !File.Exists(path)) continue;
                var info=new FileInfo(path);
                if (String.Equals(info.DirectoryName,folder,StringComparison.OrdinalIgnoreCase) && info.Length>0 &&
                    (info.Attributes&FileAttributes.ReparsePoint)==0 && info.Extension.ToLowerInvariant()=="."+fmt) return info.FullName;
            }
            throw new IOException("未取得有效文件，请稍后再取回。");
        }
        public string Collect(Library library,string id,string day)
        {
            var result=call(new[]{"task",id,"--wait","--timeout","480"});
            var song=Rows(result,"songs").FirstOrDefault(s=>Read(s,"status")=="COMPLETED");
            string songId=Read(song,"songId");
            if (String.IsNullOrEmpty(songId)) throw new IOException("尚无成品，请稍后点「取回歌曲」或查看官网状态。");
            var folder=Directory.CreateDirectory(Path.Combine(Path.GetTempPath(),Guid.NewGuid().ToString("N"))).FullName;
            try
            {
                string path=Download(songId,"mp3",folder);
                string lyric=null;
                try { lyric=Download(songId,"lrc",folder); } catch (Exception) { /* Still keep the MP3. */ }
                return library.Import(path,(String.IsNullOrEmpty(day)?"":day+" ")+Library.SafeTitle(Read(song,"title")),lyric);
            }
            finally { try {Directory.Delete(folder,true);} catch (IOException) {} }
        }
    }
}
