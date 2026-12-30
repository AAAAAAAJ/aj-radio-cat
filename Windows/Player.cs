using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Threading;
using Forms = System.Windows.Forms;

namespace RadioCat
{
    public partial class Player : Window
    {
        internal readonly Library library;
        internal readonly Preferences prefs;
        internal readonly Pet cat;
        Forms.NotifyIcon tray;
        readonly DispatcherTimer clock = new DispatcherTimer {Interval=TimeSpan.FromMilliseconds(250)};
        List<Song> songs=new List<Song>();
        Song current;
        AudioPlayer audio;
        readonly bool testAudio;
        bool playing, busy, seeking, updating, ready, autoPlay, dialog;
        int filter, queue, ticks;
        readonly Random random=new Random();
        internal bool Quitting;
        internal static Brush Color(string s) => (Brush)new BrushConverter().ConvertFromString(s);
        static string Time(double s) => TimeSpan.FromSeconds(Math.Max(0,s)).ToString(@"m\:ss");
        static void Open(string path) => Process.Start(new ProcessStartInfo(path) {UseShellExecute=true});
        void Alert(string message) => MessageBox.Show(this,message,"AJ 电台猫",MessageBoxButton.OK,MessageBoxImage.Information);
        void Tell(string text) {Status.Text=text;Status.ToolTip=text;}
        internal void CopyText(string name)
        {
            try {Clipboard.SetText(Assets.Read(name));Tell("已复制，粘贴给你的 Agent");}
            catch {Alert("剪贴板暂时不可用，请稍后再试。");}
        }
        internal Player(Library storage,bool offline=false)
        {
            testAudio=offline;library=storage;prefs=storage.Prefs;
            InitializeComponent();
            Topmost=prefs.Pinned;
            cat=new Pet(this,prefs);
            Grip.MouseLeftButtonDown+=(_,e)=>{if(e.LeftButton==MouseButtonState.Pressed)DragMove();};
            Dismiss.Click+=(_,__)=>Hide();
            More.Click+=(_,__)=>Menu(More);
            Closing+=(_,e)=>{if(!Quitting){e.Cancel=true;Hide();}};
            Add.Click+=(_,__)=>Choose();Import.Click+=(_,__)=>Choose();
            Folder.Click+=(_,__)=>Open(library.Root);
            Copy.Click+=(_,__)=>CopyText("Agent.txt");
            DailyCopy.Click+=(_,__)=>CopyText("Daily.txt");
            Help.Click+=(_,__)=>Open("https://github.com/AAAAAAAJ/aj-radio-cat/blob/main/docs/HappyShrimp.md");
            Website.Click+=(_,__)=>Open("https://www.happyshrimp.cn/cli");
            Today.Click+=(_,__)=>Write(true);Compose.Click+=(_,__)=>Write(false);
            Reminder.IsChecked=prefs.Remind;
            Reminder.Click+=(_,__)=>SetReminder(Reminder.IsChecked==true);
            Prev.Click+=(_,__)=>Step(-1); Next.Click+=(_,__)=>Step(1);
            Play.Click+=(_,__)=>Toggle();
            Jump.Click+=(_,__)=>{ if(current==null || !ready)return;audio.Position=TimeSpan.FromSeconds(current.Chorus); if(!playing)Toggle(); };
            Mode.Click+=(_,__)=>{prefs.Mode=(prefs.Mode+1)%3;UpdateButtons();};
            Heart.Click+=(_,__)=>{ if(current!=null)Like(current); };
            Volume.Value=prefs.Volume;
            Volume.ValueChanged+=(_,__)=>{prefs.Volume=Volume.Value;if(audio!=null)audio.Volume=prefs.Volume;};
            Seek.PreviewMouseLeftButtonDown+=(_,__)=>seeking=true;
            Seek.AddHandler(Mouse.PreviewMouseUpEvent,new MouseButtonEventHandler((_,__)=>{if(seeking){seeking=false;SeekTo();}}),true);
            Seek.LostMouseCapture+=(_,__)=>{if(seeking){seeking=false;SeekTo();}};
            Seek.ValueChanged+=(_,__)=>{if(!updating && !seeking)SeekTo();};
            var tabs=new[]{All,Made,Liked};
            for(int i=0;i<3;i++){int index=i;tabs[i].Click+=(_,__)=>{filter=index;RenderRows();};}
            clock.Tick+=(_,__)=>{
                Tick();
                if(++ticks%32==0)
                {
                    try {RefreshSongs();CheckDaily(DateTime.Now);}
                    catch(Exception e){Tell(e.Message);}
                }
            };
            RefreshSongs();UpdateButtons();UpdateJob();
        }
        internal void Launch(bool testing)
        {
            cat.Show();ShowPanel();
            if(testing)return;
            tray=new Forms.NotifyIcon {Icon=System.Drawing.Icon.ExtractAssociatedIcon(System.Reflection.Assembly.GetExecutingAssembly().Location),
                Text="AJ 电台猫 · 点击打开歌单，右键更多",Visible=true};
            tray.MouseClick+=(_,e)=>Dispatcher.BeginInvoke(new Action(()=>{
                if(e.Button==Forms.MouseButtons.Right)Menu(cat);else{cat.Show();TogglePanel();}
            }));
            clock.Start();
            Dispatcher.BeginInvoke(new Action(()=>CheckDaily(DateTime.Now)));
        }
        void ShowPanel()
        {
            var a=SystemParameters.WorkArea;
            Height=Math.Max(MinHeight,Math.Min(602,a.Height-12));
            Left=Math.Max(a.Left+6,Math.Min(a.Right-Width-6,cat.Left-Width-6));
            Top=Math.Max(a.Top+6,Math.Min(a.Bottom-Height-6,cat.Top+(cat.Height-Height)/2));
            Show();Activate();
        }
        internal void TogglePanel() {if(IsVisible)Hide();else ShowPanel();}
        internal void Exit()
        {
            if(Quitting)return;
            Quitting=true;clock.Stop();
            if(tray!=null){tray.Visible=false;tray.Dispose();}
            if(audio!=null){prefs.Position=audio.Position.TotalSeconds;audio.Close();}
            try{library.Save();}catch(Exception e){MessageBox.Show(e.Message,"保存偏好失败");}
            Dispatcher.BeginInvoke(new Action(()=>Application.Current.Shutdown()));
        }
        internal void Menu(FrameworkElement anchor)
        {
            var m=new ContextMenu {PlacementTarget=anchor,Placement=System.Windows.Controls.Primitives.PlacementMode.MousePoint};
            Action<string,Action,bool> item=(caption,action,tick)=>{
                var entry=new MenuItem{Header=caption,IsChecked=tick};
                entry.Click+=(_,__)=>action();m.Items.Add(entry);
            };
            item(IsVisible?"收起歌单":"展开歌单",TogglePanel,false);
            item("导入本地音乐…",Choose,false);
            item("打开曲库文件夹",()=>Open(library.Root),false);
            item("刷新电台曲库",()=>{RefreshSongs();ShowPanel();},false);
            m.Items.Add(new Separator());
            item("每天一首歌…",()=>Write(true),false);
            item("每天 22:30 提醒",()=>SetReminder(!prefs.Remind),prefs.Remind);
            item("复制每日写歌提示词",()=>{ShowPanel();CopyText("Daily.txt");},false);
            item("复制给 Agent",()=>{ShowPanel();CopyText("Agent.txt");},false);
            item("开通 HappyShrimp CLI",()=>Open("https://www.happyshrimp.cn/cli"),false);
            if(prefs.Task!="")item("查看或清除任务编号…",Forget,false);
            m.Items.Add(new Separator());
            var coats=new MenuItem {Header="换只猫"};
            for(int i=0;i<Pet.Keys.Length;i++){
                int index=i;
                var choice=new MenuItem {Header=cat.NameAt(i),IsChecked=prefs.Cat==i};
                choice.Click+=(_,__)=>cat.Change(index);coats.Items.Add(choice);
            }
            m.Items.Add(coats);
            item("编辑猫咪名牌…",Rename,false);
            foreach(var size in new[]{120,170,230})item("桌宠大小  "+size,()=>cat.SetSize(size),prefs.Width==size);
            item("保持置顶",()=>{Topmost=cat.Topmost=prefs.Pinned=!prefs.Pinned;},prefs.Pinned);
            item("移回主屏右下角",()=>{cat.Show();cat.Reset();ShowPanel();},false);
            item("退出电台猫",Exit,false);
            m.IsOpen=true;
        }
        void Choose()
        {
            if(!IsVisible)ShowPanel();
            var picker=new Microsoft.Win32.OpenFileDialog{Multiselect=true,Title="导入音乐，保留原件",Filter="音乐|*.mp3;*.m4a;*.wav;*.flac;*.wma;*.aac"};
            if(picker.ShowDialog(this)!=true)return;
            ImportFiles(picker.FileNames);
        }
        internal void ImportFiles(string[] paths)
        {
            string first=null; int failed=0;
            foreach(string path in paths)
            {
                try {var copy=library.Import(path); if(first==null)first=copy;}
                catch{failed++;}
            }
            filter=0; RefreshSongs(first);
            if(failed>0)Tell(failed+" 首未导入，请检查文件和权限");
        }
        internal void RefreshSongs(string requested=null)
        {
            var fresh=library.Scan();
            if(requested==null && songs.Count>0 && fresh.Select(s=>(s.Id,s.Modified,s.Art)).SequenceEqual(songs.Select(s=>(s.Id,s.Modified,s.Art))))return;
            songs=fresh;
            bool empty=songs.Count==0;
            Welcome.Visibility=empty?Visibility.Visible:Visibility.Collapsed;
            Transport.Visibility=empty?Visibility.Collapsed:Visibility.Visible;
            if(empty){audio?.Close();audio=null;current=null;playing=ready=false;UpdateButtons();return;}
            var target=songs.Find(s=>s.FileName==requested && !playing)??songs.Find(s=>s.Id==current?.Id)
                ??songs.Find(s=>s.Id==prefs.Last)??songs.First();
            if(current==null || current.Id!=target.Id)SelectTrack(target,false);
            else if(current.Modified!=target.Modified || current.Art!=target.Art){current=target;Details();}
            if(requested!=null && !playing)queue=0;
            RenderRows();
        }
        List<Song> Subset(int i) => songs.Where(s=>i==0 || (i==1 ? s.Made:prefs.Favorites.Contains(s.Id))).ToList();
        void Like(Song s)
        {
            if(!prefs.Favorites.Remove(s.Id))prefs.Favorites.Add(s.Id);
            UpdateButtons(); RenderRows();
        }
        void RenderRows()
        {
            var tabs=new[]{All,Made,Liked};
            for(int i=0;i<3;i++)
            {
                tabs[i].Background=i==filter?Color("#1D665A"):Brushes.Transparent;
                tabs[i].Foreground=i==filter?Brushes.White:Color("#4E5952");
                tabs[i].Content=new[]{"全部","创作","收藏"}[i]+" "+Subset(i).Count;
            }
            List.Children.Clear();int n=0;
            foreach(var song in Subset(filter))
            {
                var row=new DockPanel {Margin=new Thickness(0,2,0,2)};
                var heart=new Button {Content=prefs.Favorites.Contains(song.Id)?"♥":"♡",Foreground=Color("#DD542C"),FontSize=17};
                heart.Click+=(_,__)=>Like(song);DockPanel.SetDock(heart,Dock.Right);row.Children.Add(heart);
                var caption=new TextBlock {Text=(current?.Id==song.Id?"▶  ":(n+1).ToString("00")+"   ")+song.Title,TextTrimming=TextTrimming.CharacterEllipsis,
                    MaxWidth=235,FontSize=13,Foreground=Color("#184F43")};
                var b=new Button {Content=caption,ToolTip=song.Title+"  ·  "+song.Format,Padding=new Thickness(8,6,8,6)};
                b.HorizontalAlignment=HorizontalAlignment.Left;
                b.Click+=(_,__)=>{queue=filter;if(current?.Id==song.Id)Toggle();else SelectTrack(song,true);};
                row.Children.Add(b);List.Children.Add(new Border {Child=row,CornerRadius=new CornerRadius(10),Background=current?.Id==song.Id?Color("#DDEEDD"):Brushes.Transparent});
                n++;
            }
            if(n==0)List.Children.Add(new TextBlock{Text=filter==2?"点爱心，收藏喜欢的歌":"创作的歌会出现在这里",Margin=new Thickness(8,12,0,0)});
        }
        void Details()
        {
            Info.Text=current.Format;Now.Text=current.Title;Now.ToolTip=current.Title;
            try{current.Parse();}catch{Tell("无法读取歌词，仍可播放音频");}
            Jump.Visibility=current.Chorus>0?Visibility.Visible:Visibility.Collapsed;
            BitmapImage cover=null;
            if(current.Art!=null)try{
                using(var stream=File.OpenRead(current.Art)){
                    cover=new BitmapImage();cover.BeginInit();cover.CacheOption=BitmapCacheOption.OnLoad;
                    cover.DecodePixelWidth=250;cover.StreamSource=stream;cover.EndInit();cover.Freeze();
                }
            }catch{cover=null;}
            Album.Background=new ImageBrush(cover??Pet.Picture("cover")){Stretch=Stretch.UniformToFill};
        }
        void SelectTrack(Song song,bool start)
        {
            double resume=current==null && prefs.Last==song.Id?prefs.Position:0;
            audio?.Close();audio=null;current=song;prefs.Last=song.Id;
            ready=playing=false;autoPlay=start;
            Details();UpdateButtons();RenderRows();
            var player=new AudioPlayer(testAudio) { Volume=prefs.Volume };audio=player;
            player.MediaOpened+=(_,__)=>{
                if(audio!=player)return;
                ready=true; Seek.Maximum=player.NaturalDuration.HasTimeSpan?Math.Max(.01,player.NaturalDuration.TimeSpan.TotalSeconds):1;
                Duration.Text=Time(Seek.Maximum);
                if(resume>0 && resume<Seek.Maximum)player.Position=TimeSpan.FromSeconds(resume);
                if(autoPlay)Toggle();Tick();
            };
            player.MediaFailed+=(_,__)=>{if(player==audio){ready=playing=autoPlay=false;UpdateButtons();Tell("播放失败，请检查格式和系统媒体组件");}};
            player.MediaEnded+=(_,__)=>{if(player==audio){if(prefs.Mode==2){player.Position=TimeSpan.Zero;player.Play();}else Step(1);}};
            try{player.Open(new Uri(song.FileName,UriKind.Absolute));}catch(DllNotFoundException){Tell("请完整解压，确保 AJAudio.dll 在程序旁边");}catch{Tell("无法播放，请检查音频文件");}
        }
        internal void Toggle()
        {
            if(current==null){Choose();return;}
            if(!ready){autoPlay=!autoPlay;return;}
            if(playing)audio.Pause();else{if(audio.Position.TotalSeconds>=Seek.Maximum-.05)audio.Position=TimeSpan.Zero;audio.Play();}
            playing=!playing;UpdateButtons();
        }
        void Step(int dir)
        {
            var group=Subset(queue);if(group.Count==0)group=songs;
            if(group.Count==0)return;
            int index=group.FindIndex(s=>s.Id==current?.Id);
            int offset=prefs.Mode==1 && group.Count>1 ? random.Next(1,group.Count) : dir;
            SelectTrack(group[(index+group.Count+offset)%group.Count],true);
        }
        void UpdateButtons()
        {
            Play.Content=playing?"\uE769":"\uE768";Play.ToolTip=playing?"暂停":"播放";
            OnAir.Visibility=playing?Visibility.Visible:Visibility.Collapsed;
            cat.SetPlaying(playing);
            Mode.Content=new[]{"\uE8EE","\uE8B1","\uE8ED"}[prefs.Mode];
            Mode.ToolTip=new[]{"列表循环","随机播放","单曲循环"}[prefs.Mode];
            bool liked=current!=null && prefs.Favorites.Contains(current.Id);
            Heart.Content=liked?"\uEB52":"\uEB51";Heart.Foreground=liked?Color("#FF663D"):Color("#20282B");
        }
        void SeekTo(){if(ready)audio.Position=TimeSpan.FromSeconds(Seek.Value);}
        void Tick()
        {
            if(!ready || current==null)return;
            if(playing && audio.Ended)
            {
                if(prefs.Mode==2){audio.Position=TimeSpan.Zero;audio.Play();}
                else Step(1);
                return;
            }
            double seconds=audio.Position.TotalSeconds;
            if(!seeking){updating=true;Seek.Value=seconds;updating=false;}
            Elapsed.Text=Time(seconds);
            Line.Text=current.Lines.LastOrDefault(l=>l.Key<=seconds).Value??(playing?"♪    ·    ♪":"点播放，猫咪会跟着音乐点头");
        }
    }
}
