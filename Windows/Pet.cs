using System;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Animation;
using System.Windows.Media.Imaging;

namespace RadioCat
{
    internal sealed class Pet : Window
    {
        internal static readonly string[] Keys = {"orange","ragdoll","calico","silver","devon","classic"};
        internal static readonly string[] Names = {"奶黄包","云朵","眨眨","银耳","卷卷","墨豆"};
        static readonly double[,] Coords = {
            {1086,1448,720,1275,1427}, {1086,1448,730,1281,1426}, {1122,1402,728,1199,1341},
            {1086,1448,702,1262,1414}, {1086,1448,723,1263,1422}, {200,176,141,120,176}
        };
        readonly Player owner;
        readonly Preferences prefs;
        readonly Image image = new Image();
        readonly Canvas body = new Canvas {Width=200,Height=210};
        readonly TranslateTransform lift = new TranslateTransform();
        readonly Border dial, rotate, label;
        Point start;
        bool moved, running;
        internal static BitmapImage Picture(string key)
        {
            var bmp = new BitmapImage();
            bmp.BeginInit();
            bmp.UriSource=new Uri("pack://application:,,,/Art/"+key+".png",UriKind.Absolute);
            bmp.DecodePixelWidth=512;
            bmp.CacheOption=BitmapCacheOption.OnLoad;
            bmp.EndInit(); bmp.Freeze(); return bmp;
        }
        Border Badge(string tooltip,string fg,string bg,string font,int size,double radius,Action action)
        {
            var item=new Border {Background=Player.Color(bg),CornerRadius=new CornerRadius(radius),Cursor=Cursors.Hand,
                ToolTip=tooltip, BorderThickness=new Thickness(1.5), BorderBrush=Player.Color("#FBE4AC"),
                Child=new TextBlock {Foreground=Player.Color(fg),FontFamily=new FontFamily(font),FontSize=size,
                    FontWeight=FontWeights.SemiBold,VerticalAlignment=VerticalAlignment.Center,
                    TextTrimming=TextTrimming.CharacterEllipsis,HorizontalAlignment=HorizontalAlignment.Center}};
            item.MouseLeftButtonDown+=(_,e)=>e.Handled=true;
            item.MouseLeftButtonUp+=(_,e)=>{e.Handled=true;action();};
            item.MouseEnter+=(_,__)=>item.Opacity=.82;
            item.MouseLeave+=(_,__)=>item.Opacity=1;
            body.Children.Add(item);
            return item;
        }
        public Pet(Player player,Preferences settings)
        {
            owner=player; prefs=settings;
            WindowStyle=WindowStyle.None; ResizeMode=ResizeMode.NoResize; AllowsTransparency=true;
            Background=Brushes.Transparent; ShowInTaskbar=false; Topmost=prefs.Pinned;
            Title="AJ 电台猫"; ShowActivated=false;
            Content=new Viewbox {Child=body};
            image.Stretch=Stretch.Fill; image.RenderTransform=lift;
            image.ToolTip="点猫看歌单 · 拖动换位置 · 右键打开菜单";
            RenderOptions.SetBitmapScalingMode(image,BitmapScalingMode.HighQuality);
            body.Children.Add(image);
            dial=Badge("播放或暂停","#362413","#F4CE84","Segoe MDL2 Assets",10,10,owner.Toggle);
            dial.Width=dial.Height=18;
            rotate=Badge("换只猫","#FFF8E2","#193D36","Segoe MDL2 Assets",16,17,()=>Change((prefs.Cat+1)%Keys.Length));
            rotate.Width=rotate.Height=32;
            ((TextBlock)rotate.Child).Text="\uE72C";
            Canvas.SetLeft(rotate,158); Canvas.SetTop(rotate,130);
            label=Badge("编辑这只猫的名字","#1D4E43","#FFF3D0","Microsoft YaHei UI",16,15,owner.Rename);
            label.Height=28; label.MaxWidth=188; label.Padding=new Thickness(12,0,12,0);
            Canvas.SetTop(label,177);
            MouseLeftButtonDown+=(_,e)=>{start=e.GetPosition(this);moved=false;CaptureMouse();};
            MouseMove+=(_,e)=>{
                if (!IsMouseCaptured || e.LeftButton!=MouseButtonState.Pressed) return;
                var d=e.GetPosition(this)-start;
                if (!moved && d.Length<4) return;
                moved=true;Left+=d.X;Top+=d.Y;
            };
            MouseLeftButtonUp+=(_,e)=>{if(!IsMouseCaptured)return;ReleaseMouseCapture();if(!moved)owner.TogglePanel();};
            MouseRightButtonUp+=(_,e)=>owner.Menu(this);
            Closing+=(_,e)=>{ if(!owner.Quitting){e.Cancel=true;owner.Exit();} };
            Change(prefs.Cat); SetSize(prefs.Width); Reset();
        }
        public string NameAt(int i) => prefs.Names.TryGetValue(Keys[i],out var n) ? n : Names[i];
        public void Change(int i)
        {
            if (i<0 || i>=Keys.Length) i=0;
            prefs.Cat=i;
            image.Source=Picture(Keys[i]);
            double scale=i==5?1:167/Coords[i,4], y=i==5?0:4;
            image.Width=Coords[i,0]*scale;image.Height=Coords[i,1]*scale;
            double x=100-image.Width/2;
            Canvas.SetLeft(image,x);Canvas.SetTop(image,y);
            Canvas.SetLeft(dial,x+Coords[i,2]*scale-9);
            Canvas.SetTop(dial,y+Coords[i,3]*scale-9);
            ((TextBlock)label.Child).Text=NameAt(i);
            label.Measure(new Size(188,28));
            Canvas.SetLeft(label,100-label.DesiredSize.Width/2);
            label.ToolTip=NameAt(i)+" · 点这里改名";
            SetPlaying(running);
        }
        public void SetPlaying(bool playing)
        {
            ((TextBlock)dial.Child).Text=playing?"\uE769":"\uE768";
            if (running==playing) return;
            running=playing;
            lift.BeginAnimation(TranslateTransform.YProperty,playing && SystemParameters.ClientAreaAnimation ?
                new DoubleAnimation(0,-3,TimeSpan.FromMilliseconds(360)){AutoReverse=true,RepeatBehavior=RepeatBehavior.Forever,
                    EasingFunction=new SineEase { EasingMode=EasingMode.EaseInOut }} : null);
        }
        public void SetSize(double width)
        {
            Width=prefs.Width=Math.Max(120,Math.Min(240,width));Height=Width*1.05;
            if (IsVisible) Reset();
        }
        public void Reset()
        {
            var bounds=SystemParameters.WorkArea;
            Left=bounds.Right-Width-20;Top=bounds.Bottom-Height-25;
        }
    }
}
