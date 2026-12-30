using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Media;

[assembly: DefaultDllImportSearchPaths(DllImportSearchPath.AssemblyDirectory | DllImportSearchPath.System32)]

namespace RadioCat
{
    // MP3, WAV and FLAC use the packaged decoder. Other formats use Windows codecs.
    internal sealed class AudioPlayer
    {
        const string Engine="AJAudio.dll";
        [DllImport(Engine, ExactSpelling=true, CharSet=CharSet.Unicode)] static extern IntPtr radio_open(string path,int offline);
        [DllImport(Engine)] static extern void radio_close(IntPtr t);
        [DllImport(Engine)] static extern void radio_play(IntPtr t);
        [DllImport(Engine)] static extern void radio_pause(IntPtr t);
        [DllImport(Engine)] static extern void radio_volume(IntPtr t,float value);
        [DllImport(Engine)] static extern void radio_seek(IntPtr t,float value);
        [DllImport(Engine)] static extern float radio_position(IntPtr t);
        [DllImport(Engine)] static extern float radio_duration(IntPtr t);
        [DllImport(Engine)] static extern int radio_end(IntPtr t);
        [DllImport(Engine)] static extern float radio_render_test(IntPtr t,int blocks);
        IntPtr handle;
        MediaPlayer system;
        double gain=.45;
        readonly bool offline;
        public event EventHandler MediaOpened,MediaEnded,MediaFailed;
        public AudioPlayer(bool test){offline=test;}
        public double Volume
        {
            get => gain;
            set {gain=value;if(handle!=IntPtr.Zero)radio_volume(handle,(float)value);if(system!=null)system.Volume=value;}
        }
        public TimeSpan Position
        {
            get => handle!=IntPtr.Zero ? TimeSpan.FromSeconds(radio_position(handle)) : system?.Position??TimeSpan.Zero;
            set {if(handle!=IntPtr.Zero)radio_seek(handle,(float)value.TotalSeconds);else if(system!=null)system.Position=value;}
        }
        public Duration NaturalDuration => handle!=IntPtr.Zero ? new Duration(TimeSpan.FromSeconds(radio_duration(handle))) : system.NaturalDuration;
        public void Open(Uri source)
        {
            string ext=Path.GetExtension(source.LocalPath).ToLowerInvariant();
            if(ext==".mp3" || ext==".wav" || ext==".flac")
            {
                handle=radio_open(source.LocalPath,offline?1:0);
                if(handle!=IntPtr.Zero){Volume=gain;MediaOpened?.Invoke(this,EventArgs.Empty);return;}
                if(offline)throw new IOException("Unable to initialize portable audio");
            }
            system=new MediaPlayer {Volume=gain};
            system.MediaOpened+=(_,e)=>MediaOpened?.Invoke(this,e);
            system.MediaEnded+=(_,e)=>MediaEnded?.Invoke(this,e);
            system.MediaFailed+=(_,e)=>MediaFailed?.Invoke(this,e);
            system.Open(source);
        }
        public void Play(){if(handle!=IntPtr.Zero)radio_play(handle);else system?.Play();}
        public void Pause(){if(handle!=IntPtr.Zero)radio_pause(handle);else system?.Pause();}
        public bool Ended => handle!=IntPtr.Zero && radio_end(handle)!=0;
        public float Render(int blocks)=>offline && handle!=IntPtr.Zero ? radio_render_test(handle,blocks) : -1;
        public void Close()
        {
            if(handle!=IntPtr.Zero){radio_close(handle);handle=IntPtr.Zero;}
            system?.Close();system=null;
        }
    }
}
