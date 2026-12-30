using System;
using System.IO;
using System.Linq;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using Json = System.Collections.Generic.Dictionary<string,object>;

namespace RadioCat
{
    public partial class Player
    {
        static void Require(bool condition,string name)
        {
            if(!condition)throw new InvalidOperationException(name);
        }
        static void Capture(Window w,string output)
        {
            w.UpdateLayout();
            var image=new RenderTargetBitmap((int)w.ActualWidth*2,(int)w.ActualHeight*2,192,192,PixelFormats.Pbgra32);
            image.Render(w);
            var png=new PngBitmapEncoder();
            png.Frames.Add(BitmapFrame.Create(image));
            using(var file=File.Create(output))png.Save(file);
        }
        static void Silence(string file)
        {
            using(var w=new BinaryWriter(File.Create(file)))
            {
                w.Write("RIFF".ToCharArray());w.Write(36+48000);w.Write("WAVEfmt ".ToCharArray());
                w.Write(16);w.Write((short)1);w.Write((short)1);w.Write(8000);w.Write(16000);
                w.Write((short)2);w.Write((short)16);w.Write("data".ToCharArray());w.Write(48000);var impulse=new byte[48000];impulse[1601]=90;w.Write(impulse);
            }
        }
        internal static int SelfTest(Application app)
        {
            string temp=Directory.CreateDirectory(Path.Combine(Path.GetTempPath(),"RadioCat-"+Guid.NewGuid().ToString("N"))).FullName;
            string qa=Directory.CreateDirectory(Path.Combine(Environment.CurrentDirectory,"windows-qa")).FullName;
            string log=Path.Combine(qa,"test.txt");
            Action<string> note=s=>File.AppendAllText(log,s+Environment.NewLine);
            try
            {
                var library=new Library(temp,temp);
                var ui=new Player(library,true);
                ui.Launch(true);
                app.Dispatcher.BeginInvoke(new Action(async ()=>{
                    try
                    {
                        await Task.Delay(400);
                        Require(ui.songs.Count==0 && ui.Welcome.IsVisible,"welcome panel");
                        Capture(ui,Path.Combine(qa,"welcome.png"));
                        for(int i=0;i<Pet.Keys.Length;i++){
                            ui.cat.Change(i);
                            Capture(ui.cat,Path.Combine(qa,Pet.Keys[i]+".png"));
                        }
                        Require(Assets.Read("Agent.txt").Contains("Windows") && Assets.Read("Daily.txt").Contains("每天"),"guide resources");
                        note("PASS  WPF launch, empty library, six pets and Agent instructions.");
                        var wave=Path.Combine(temp,"屋檐下的鼓手.wav");Silence(wave);
                        File.WriteAllText(Path.ChangeExtension(wave,".lrc"),"[00:00.00]檐下的雨，敲了三声\n[00:01.00][Chorus]\n[00:01.10]你拍爪子，我来合声");
                        ui.ImportFiles(new[]{wave});
                        Require(ui.songs.Count==1 && ui.current.Lines.Count==2 && ui.current.Chorus==1,"local lyrics");
                        ui.Like(ui.current);
                        Require(ui.ready,"portable WAV decoder failed");
                        ui.Toggle();
                        float peak=ui.audio.Render(75);
                        Require(peak>.01 && ui.audio.Position.TotalMilliseconds>600,"WAV PCM did not advance");
                        ui.Toggle();
                        var held=ui.audio.Position;
                        ui.audio.Render(10);
                        Require(held==ui.audio.Position,"pause");
                        ui.audio.Position=TimeSpan.FromSeconds(1.25);
                        ui.Toggle();ui.audio.Render(10);ui.Toggle();ui.Tick();
                        Require(ui.audio.Position.TotalMilliseconds>1200 && ui.Line.Text=="你拍爪子，我来合声","seek and sync");
                        note("PASS  Windows audio engine (offline PCM): WAV, impulse peak "+peak+", playback, pause, seek, synchronized lyrics.");
                        string duplicate=library.Import(wave);
                        Require(duplicate!=ui.current.FileName && File.Exists(wave),"non-destructive import");
                        File.Delete(duplicate);
                        Require(ui.Subset(2).Count==1,"favorites");
                        note("PASS  Chinese paths, WAV import, duplicate safety, favorites, synced lyrics and chorus.");
                        var day=new DateTime(2026,12,30,22,30,0);
                        var p=library.Prefs;
                        Require(!p.Due(day),"opt-in only");p.Remind=true;
                        Require(!p.Due(day.AddMinutes(-1)) && p.Due(day),"schedule");
                        p.Reminded=Assets.DateKey(day);
                        Require(!p.Due(day) && p.Due(day.AddDays(1)) && Assets.Style(day)!=Assets.Style(day.AddDays(1)),"dedup and rotation");
                        p.Unclear=true;
                        Require(!p.Due(day.AddDays(1)),"unknown submission");
                        p.Unclear=false;
                        int submits=0;
                        var mock=new HappyShrimp(a=>{
                            switch(a[0]){
                                case "whoami": return new Json();
                                case "limits": return new Json{{"cliGenerationAllowed",true}};
                                case "models": return new Json{{"models",new[]{new Json{{"name",HappyShrimp.Model}}}}};
                                case "quote": return new Json{{"price",17}};
                                case "generate":
                                    Require(a.Last()=="17" && a.Contains("--max-credits") && a.Contains("--yes"),"bounded quote");
                                    submits++;return new Json{{"generationId","mock-1"}};
                                case "task": Require(a[1]=="mock-1","resume");return new Json{{"songs",new[]{new Json{{"status","COMPLETED"},{"songId","mock-2"},{"title","窗台上的小夜曲"}}}}};
                                case "download":
                                    Require(a[1]=="mock-2","song id");
                                    string path=Path.Combine(a.Last(),"track."+a[3]);
                                    if(a[3]=="mp3"){
                                        using(var f=File.Create(path)){
                                            byte[] frame=new byte[417];frame[0]=255;frame[1]=251;frame[2]=144;
                                            for(int i=0;i<100;i++)f.Write(frame,0,frame.Length);
                                        }
                                    }else File.Copy(Path.ChangeExtension(wave,".lrc"),path);
                                    return new Json{{"files",new[]{new Json{{"path",path}}}}};
                                default: throw new InvalidOperationException();
                            }
                        });
                        var prompt=Assets.Prompt("雨点落在窗台上",day);
                        int price=mock.Quote(prompt);Require(price==17 && submits==0,"quote only");
                        p.Task=mock.Submit(prompt,price);p.TaskDay=Assets.DateKey(day);library.Save();
                        var restarted=new Library(temp,temp);
                        Require(!restarted.Prefs.Due(day.AddDays(1)),"pending task suppression");
                        string mp3=mock.Collect(restarted,restarted.Prefs.Task,restarted.Prefs.TaskDay);
                        Require(submits==1 && restarted.HasDay(p.TaskDay) && File.Exists(Path.ChangeExtension(mp3,".lrc")),"daily import");
                        var audioTest=new AudioPlayer(true);
                        audioTest.Open(new Uri(mp3));
                        audioTest.Play();audioTest.Render(60);
                        Require(audioTest.Position.TotalMilliseconds>400,"MP3 not decoded");
                        note("PASS  MP3 decoder advanced "+audioTest.Position.TotalMilliseconds+" ms in offline playback.");
                        audioTest.Close();
                        p.Task="";p.TaskDay="";p.Remind=false;ui.RefreshSongs();
                        await Task.Delay(200);Capture(ui,Path.Combine(qa,"player.png"));
                        note("PASS  22:30 reminder, rollover, duplicate suppression, mocked quote, cap, restart, MP3/LRC collection.");
                        ui.audio?.Close();app.Shutdown(0);
                    }
                    catch(Exception ex){note(ex.ToString());app.Shutdown(2);}
                }));
                return app.Run();
            }
            catch(Exception ex){note(ex.ToString());return 2;}
            finally{try{Directory.Delete(temp,true);}catch(IOException){}}
        }
    }
}
