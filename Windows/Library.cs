using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Text;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;

namespace RadioCat
{
    internal static class Assets
    {
        public static string Read(string name)
        {
            using (var resource = Assembly.GetExecutingAssembly().GetManifestResourceStream(name))
            using (var reader = new StreamReader(resource, Encoding.UTF8)) return reader.ReadToEnd();
        }
        public static readonly string[] Styles = Read("Styles.txt").Split(new[] {'\n','\r'}, StringSplitOptions.RemoveEmptyEntries);
        public static string DateKey(DateTime now) => now.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
        public static string Style(DateTime now) => Styles[Math.Abs((now.Date - new DateTime(2000,1,1)).Days) % Styles.Length];
        public static string Prompt(string story, DateTime day) =>
            "写一首原创中文歌。" + Style(day) + "。今天的一个瞬间：" + story.Trim() +
            "。用一个具体声音开场，副歌只抓住一个容易哼的小句子，第二段换一个视角，结尾呼应开头。口语自然，避免流水账，不唱日期。";
    }

    internal sealed class Preferences
    {
        public int Cat, Mode;
        public double Width = 170, Volume = .45, Position;
        public bool Pinned = true, Remind, Unclear;
        public string Last = "", Task = "", TaskDay = "", Written = "", Reminded = "";
        public Dictionary<string,string> Names = new Dictionary<string,string>();
        public List<string> Favorites = new List<string>();
        public bool Due(DateTime now) => Remind && now.TimeOfDay >= new TimeSpan(22,30,0)
            && Reminded != Assets.DateKey(now) && Written != Assets.DateKey(now) && !Unclear && String.IsNullOrEmpty(Task);
    }

    internal sealed class Song
    {
        public string FileName, Title, Art, Lrc, Id;
        public bool Made;
        public DateTime Modified;
        public double Chorus;
        public readonly SortedDictionary<double,string> Lines = new SortedDictionary<double,string>();
        public string Format => (Made ? "HappyShrimp" : "本地音乐") + "  ·  " + Path.GetExtension(FileName).Substring(1).ToUpperInvariant();
        public Song(string path, bool made)
        {
            FileName = path;
            Title = Path.GetFileNameWithoutExtension(path);
            Id = (made ? "made/" : "local/") + Path.GetFileName(path);
            Made = made;
            Lrc = Path.ChangeExtension(path, ".lrc");
            Art = new[] {".jpg",".png",".jpeg"}.Select(ext=>Path.ChangeExtension(path,ext)).FirstOrDefault(File.Exists);
            Modified = File.GetLastWriteTimeUtc(path);
            if (File.Exists(Lrc)) Modified = new[] {Modified,File.GetLastWriteTimeUtc(Lrc)}.Max();
        }
        public void Parse()
        {
            Lines.Clear(); Chorus = 0;
            if (!File.Exists(Lrc) || new FileInfo(Lrc).Length > 2*1024*1024) return;
            foreach (var line in File.ReadLines(Lrc, Encoding.UTF8))
            {
                var m = Regex.Match(line, @"^\[(\d{1,4}):(\d{1,2}(?:\.\d{1,3})?)\](.*)$");
                if (!m.Success) continue;
                double time = 60*int.Parse(m.Groups[1].Value) + double.Parse(m.Groups[2].Value,CultureInfo.InvariantCulture);
                string text = m.Groups[3].Value.Trim();
                if (text.StartsWith("[Chorus]",StringComparison.OrdinalIgnoreCase) && Chorus == 0) Chorus = time;
                if (text.Length > 0 && !text.StartsWith("[")) Lines[time] = text;
            }
        }
    }

    internal sealed class Library
    {
        public readonly string Root, Made, Settings;
        public Preferences Prefs;
        public static readonly string[] Audio = {".mp3",".wav",".m4a",".wma",".aac",".flac"};
        static readonly string[] Extras = {".lrc",".jpg",".jpeg",".png"};
        public Library(string music, string appData)
        {
            if (String.IsNullOrEmpty(music)) music = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile),"Music");
            Root = Directory.CreateDirectory(Path.Combine(music,"AJ Radio Cat")).FullName;
            Made = Directory.CreateDirectory(Path.Combine(Root,"HappyShrimp")).FullName;
            Settings = Path.Combine(Directory.CreateDirectory(Path.Combine(appData,"AJRadioCat")).FullName,"settings.json");
            Prefs = File.Exists(Settings) ? new JavaScriptSerializer().Deserialize<Preferences>(File.ReadAllText(Settings)) : new Preferences();
            if (Prefs == null) throw new InvalidDataException("无法读取偏好设置，请先备份 settings.json。");
        }
        public void Save()
        {
            string temp = Settings + ".tmp";
            File.WriteAllText(temp,new JavaScriptSerializer().Serialize(Prefs),new UTF8Encoding(false));
            if (File.Exists(Settings)) File.Replace(temp,Settings,null);
            else File.Move(temp,Settings);
        }
        public List<Song> Scan()
        {
            return new[] {Made,Root}.SelectMany(dir => Directory.EnumerateFiles(dir)
                .Where(p=>!Path.GetFileName(p).StartsWith(".") && Audio.Contains(Path.GetExtension(p),StringComparer.OrdinalIgnoreCase)
                    && (File.GetAttributes(p) & (FileAttributes.Hidden | FileAttributes.ReparsePoint)) == 0)
                .Select(p=>new Song(p,dir==Made))).OrderByDescending(s=>s.Modified).ThenBy(s=>s.Title).ToList();
        }
        public bool HasDay(string day) => Prefs.Written == day || Directory.EnumerateFiles(Made,day+" *")
            .Any(p=>Audio.Contains(Path.GetExtension(p),StringComparer.OrdinalIgnoreCase));
        public static string SafeTitle(string raw)
        {
            var title = new string(raw.Where(c=>!Path.GetInvalidFileNameChars().Contains(c)).Take(80).ToArray()).Trim(' ','.');
            if (title.Length == 0) return "新歌";
            if (Regex.IsMatch(title,@"^(CON|PRN|AUX|NUL|COM\d|LPT\d)(\.|$)", RegexOptions.IgnoreCase)) title = "_" + title;
            return title;
        }
        public string Import(string source, string title=null, string lyric=null)
        {
            string folder = title == null ? Root : Made;
            string ext = Path.GetExtension(source).ToLowerInvariant();
            if (!Audio.Contains(ext) || new FileInfo(source).Length==0) throw new InvalidDataException("音频为空或格式不支持。");
            if (String.Equals(Path.GetDirectoryName(Path.GetFullPath(source)),folder,StringComparison.OrdinalIgnoreCase)) return source;
            string name = SafeTitle(title ?? Path.GetFileNameWithoutExtension(source));
            string stem = Path.Combine(folder,name);
            for (int i=2;Audio.Concat(Extras).Any(e=>File.Exists(stem+e));i++) stem = Path.Combine(folder,name+" ("+i+")");
            string temp = Path.Combine(folder,"."+Guid.NewGuid().ToString("N")+".part");
            try
            {
                File.Copy(source,temp);
                foreach (var e in Extras)
                {
                    string extra = e==".lrc" && lyric!=null ? lyric : Path.ChangeExtension(source,e);
                    if (File.Exists(extra) && (File.GetAttributes(extra) & FileAttributes.ReparsePoint)==0)
                    {
                        try { File.Copy(extra,stem+e); } catch (IOException) {} catch (UnauthorizedAccessException) {}
                    }
                }
                File.Move(temp,stem+ext);
                return stem+ext;
            }
            finally { if (File.Exists(temp)) File.Delete(temp); }
        }
    }
}
