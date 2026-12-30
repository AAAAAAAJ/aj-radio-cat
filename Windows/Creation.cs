using System;
using System.IO;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;

namespace RadioCat
{
    public partial class Player
    {
        string Ask(string title,string hint,string value,string ok,int limit)
        {
            var root=new StackPanel{Margin=new Thickness(24)};
            var window=new Window{Owner=this,ShowInTaskbar=false,WindowStartupLocation=WindowStartupLocation.CenterOwner,
                Title="AJ 电台猫",Width=396,SizeToContent=SizeToContent.Height,ResizeMode=ResizeMode.NoResize,
                Background=Color("#FFF9EB"),FontFamily=FontFamily,Content=root,Topmost=Topmost};
            root.Children.Add(new TextBlock{Text=title,FontWeight=FontWeights.Bold,FontSize=19,Foreground=Color("#1D665A")});
            root.Children.Add(new TextBlock{Text=hint,TextWrapping=TextWrapping.Wrap,Margin=new Thickness(0,10,0,12),LineHeight=21});
            var field=new TextBox{Text=value,MaxLength=limit,TextWrapping=TextWrapping.Wrap,FontSize=14,
                AcceptsReturn=limit>40,Height=limit>40?95:40,Padding=new Thickness(8),VerticalScrollBarVisibility=ScrollBarVisibility.Auto};
            root.Children.Add(field);
            var actions=new StackPanel{Orientation=Orientation.Horizontal,HorizontalAlignment=HorizontalAlignment.Right,Margin=new Thickness(0,18,0,0)};
            var cancel=new Button{Content="取消",IsCancel=true,MinWidth=76,Height=32,Margin=new Thickness(0,0,8,0)};
            var submit=new Button{Content=ok,MinWidth=96,Height=32,Background=Color("#1D665A"),Foreground=Brushes.White};
            submit.Click+=(_,__)=>{if(!String.IsNullOrWhiteSpace(field.Text)){window.DialogResult=true;}else field.Focus();};
            actions.Children.Add(cancel);actions.Children.Add(submit);root.Children.Add(actions);
            window.ContentRendered+=(_,__)=>{field.SelectAll();field.Focus();};
            dialog=true;
            try{return window.ShowDialog()==true?field.Text.Trim():null;}
            finally{dialog=false;}
        }
        internal void Rename()
        {
            if(!IsVisible)ShowPanel();
            int catIndex=prefs.Cat;
            string next=Ask("给这只猫起个名字","名字只保存在这台电脑上。",cat.NameAt(catIndex),"保存",16);
            if(next==null)return;
            prefs.Names[Pet.Keys[catIndex]]=next;cat.Change(catIndex);library.Save();
        }
        void SetReminder(bool enabled)
        {
            prefs.Remind=enabled;Reminder.IsChecked=enabled;library.Save();
            Tell(enabled?"应用运行时每天 22:30 提醒":"已暂停每日提醒");
        }
        void CheckDaily(DateTime now)
        {
            if(busy || dialog || !prefs.Due(now) || library.HasDay(Assets.DateKey(now)))return;
            prefs.Reminded=Assets.DateKey(now);library.Save();
            ShowPanel();Write(true);
        }
        void UpdateJob(string message=null)
        {
            Today.IsEnabled=Compose.IsEnabled=!busy;
            Compose.Content=busy?"请稍候":prefs.Unclear?"查历史":prefs.Task!=""?"取回歌曲":"写首歌";
            Tell(message??(prefs.Unclear?"上次提交待核对，请勿重复提交":prefs.Task!=""?"有一首歌等待取回":"确认积分后生成 1 首"));
        }
        void Forget()
        {
            if(busy || prefs.Task=="")return;
            if(!IsVisible)ShowPanel();
            if(MessageBox.Show(this,"任务编号："+prefs.Task+"\n请先记录编号并核实官网状态。清除本地记录不会退款或撤销云端任务。是否清除？",
                "取回任务",MessageBoxButton.YesNo,MessageBoxImage.Question,MessageBoxResult.No)!=MessageBoxResult.Yes)return;
            prefs.Task="";prefs.TaskDay="";library.Save();UpdateJob();
        }
        async void Write(bool daily)
        {
            if(busy || dialog)return;
            if(!IsVisible)ShowPanel();
            if(prefs.Unclear)
            {
                var choice=MessageBox.Show(this,"请先核对官网历史和扣费。选择「是」打开官网，「否」表示已核对并清除提醒。选择「取消」保留提醒。",
                    "上次提交结果不明",MessageBoxButton.YesNoCancel,MessageBoxImage.Warning,MessageBoxResult.Cancel);
                if(choice==MessageBoxResult.Yes)Open("https://www.happyshrimp.cn/");
                if(choice==MessageBoxResult.No){prefs.Unclear=false;prefs.TaskDay="";library.Save();UpdateJob();}
                return;
            }
            var now=DateTime.Now;
            string day=daily?Assets.DateKey(now):"";
            if(daily && prefs.Task=="" && library.HasDay(day)){Alert("今天已经写过一首了。请到「创作」查看，或去官网核对任务。");return;}
            string prompt=null;
            if(prefs.Task=="")
            {
                string story=Ask(daily?"今天，想记住哪个瞬间？":"今天想唱哪件小事？",
                    (daily?"今日曲风 · "+Assets.Style(now)+"\n":"描述故事和喜欢的曲风。\n")+
                    "查价会把这段文字发给国内站。也可以只复制提示词给 Agent。",
                    daily?"":"下雨天，窗台上的小猫把雨点听成鼓点。写一首轻快的原创中文民谣。","查报价",280);
                if(story==null)return;
                prompt=daily?Assets.Prompt(story,now):story;
                if(prompt.StartsWith("-")){Tell("请不要用短横线开头");return;}
            }
            var cli=HappyShrimp.Find();
            if(cli==null)
            {
                if(MessageBox.Show(this,"未找到 HappyShrimp CLI。要复制安装和写歌指令给自己的 Agent 吗？",
                    "先安装国内站 CLI",MessageBoxButton.YesNo)==MessageBoxResult.Yes)
                {
                    CopyText("Agent.txt");
                    if(prompt!=null)Clipboard.SetText(Assets.Read("Agent.txt")+"\r\n这一次的灵感如下，请先报价，不直接提交。\r\n"+prompt);
                }
                return;
            }
            busy=true;
            try
            {
                if(prefs.Task=="")
                {
                    UpdateJob("正在查询国内站报价…");
                    int total=await Task.Run(()=>cli.Quote(prompt));
                    if(MessageBox.Show(this,ModelLabel(total)+"\n\n"+prompt+"\n\n是否按本次报价提交？",
                        "确认生成 1 首",MessageBoxButton.YesNo,MessageBoxImage.Question,MessageBoxResult.No)!=MessageBoxResult.Yes)return;
                    prefs.TaskDay=day;prefs.Unclear=true;library.Save();
                    UpdateJob("正在提交，请不要重复操作…");
                    string id=await Task.Run(()=>cli.Submit(prompt,total));
                    prefs.Task=id;prefs.Unclear=false;
                    if(daily)prefs.Written=day;
                    library.Save();
                }
                UpdateJob("等待歌曲，稍后也能取回…");
                string path=await Task.Run(()=>cli.Collect(library,prefs.Task,prefs.TaskDay));
                prefs.Task="";prefs.TaskDay="";library.Save();filter=0;RefreshSongs(path);
                Alert("已加入「创作」\n"+Path.GetFileName(path)+(File.Exists(Path.ChangeExtension(path,".lrc"))?"":"\n未取得同步歌词，已保留音频。"));
            }
            catch(Exception error){Alert(error.Message+(prefs.Unclear?"\n请核对官网历史，切勿重复提交。":""));}
            finally{busy=false;UpdateJob();}
        }
        static string ModelLabel(int total) => "HappyShrimp 国内站 · "+HappyShrimp.Model+" · 最多 "+total+" 积分";
    }
}
