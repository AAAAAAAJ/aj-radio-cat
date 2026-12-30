using System;
using System.IO;
using System.Threading;
using System.Windows;
using System.Windows.Media;

namespace RadioCat
{
    internal static class Program
    {
        [STAThread]
        static int Main(string[] args)
        {
            var app=new Application {ShutdownMode=ShutdownMode.OnExplicitShutdown};
            if(args.Length==1 && args[0]=="--self-test")return Player.SelfTest(app);
            using(var mutex=new Mutex(true,@"Local\AJRadioCat.1",out bool first))
            {
                if(!first){MessageBox.Show("电台猫已经在运行，请点击任务栏通知区的小猫图标。","AJ 电台猫");return 0;}
                try
                {
                    var store=new Library(Environment.GetFolderPath(Environment.SpecialFolder.MyMusic),
                                          Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData));
                    var player=new Player(store);
                    player.Launch(false);
                    return app.Run();
                }
                catch(Exception ex){MessageBox.Show(ex.Message,"电台猫无法运行");return 1;}
            }
        }
    }
}
