using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Drawing.Text;
using System.Globalization;
using System.IO;
using System.Reflection;
using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Forms;
using System.Windows.Interop;
using System.Windows.Media;
using Microsoft.Win32;

[assembly: RuntimeCompatibility(WrapNonExceptionThrows = true)]
[assembly: CompilationRelaxations(8)]
[assembly: AssemblyVersion("0.0.0.0")]
namespace Driftwall
{
	internal class Display
	{
		public int Index;

		public Screen Screen;

		public Rectangle Rect;

		public ISurface Surface;

		public Wall Wall;

		public string Reason = "";
	}
	internal class App : ApplicationContext
	{
		private const string RunKey = "Software\\Microsoft\\Windows\\CurrentVersion\\Run";

		private const string DesktopKey = "HKEY_CURRENT_USER\\Control Panel\\Desktop";

		private readonly string appDir;

		public readonly string WallDir;

		private readonly Settings s;

		private readonly List<Action> uiQueue = new List<Action>();

		private readonly System.Windows.Forms.Timer uiTimer;

		private long lastChange;

		private readonly NotifyIcon tray;

		private readonly System.Windows.Forms.Timer monitor;

		private readonly System.Windows.Forms.Timer shuffle;

		private readonly System.Windows.Forms.Timer reloadTimer;

		private readonly Random rng = new Random();

		private readonly MsgWindow msg;

		private readonly FileSystemWatcher watcher;

		private readonly List<string> changedFiles = new List<string>();

		public List<Wall> Walls;

		private readonly List<Display> displays = new List<Display>();

		private IntPtr parent;

		private IntPtr insertAfter;

		private bool modernLayout;

		private bool locked;

		private bool displayOff;

		private bool layoutDirty;

		private string screenSignature = "";

		private int iconWidth = -1;

		private int tickCount;

		private GalleryForm gallery;

		private ToolStripMenuItem miSplash;

		private ToolStripMenuItem miTitle;

		private ToolStripMenuItem miWalls;

		private ToolStripMenuItem miShuffle;

		private ToolStripMenuItem miOctober;

		private ToolStripMenuItem miPause;

		private ToolStripMenuItem miFps;

		private ToolStripMenuItem miQuality;

		private ToolStripMenuItem miSafe;

		private ToolStripMenuItem miSpan;

		// One canvas: every monitor shows its own slice of a single scene laid out like the
		// Windows display arrangement (Settings > System > Display).
		private bool Spanning
		{
			get
			{
				return s.GetBool("span", true) && Screen.AllScreens.Length > 1;
			}
		}

		private ToolStripMenuItem miCovered;

		private ToolStripMenuItem miBattery;

		private ToolStripMenuItem miAwake;

		private ToolStripMenuItem miSaver;

		private ToolStripMenuItem miStartup;

		public List<string> CollectionNames
		{
			get
			{
				return Library.Collections(Walls);
			}
		}

		public int DisplayCount
		{
			get
			{
				return Math.Max(1, displays.Count);
			}
		}

		public int RenderScalePercent
		{
			get
			{
				return s.GetInt("quality", 75);
			}
		}

		private string SaverPath
		{
			get
			{
				return Path.Combine(appDir, "Driftwall.scr");
			}
		}

		public App(string appDir)
		{
			this.appDir = appDir;
			WallDir = Path.Combine(appDir, "wallpapers");
			Directory.CreateDirectory(WallDir);
			s = new Settings(Path.Combine(appDir, "settings.ini"));
			uiTimer = new System.Windows.Forms.Timer();
			uiTimer.Interval = 200;
			System.Windows.Forms.Timer timer = uiTimer;
			EventHandler value = delegate
			{
				DrainUi();
			};
			timer.Tick += value;
			uiTimer.Start();
			Walls = Library.Scan(WallDir);
			tray = new NotifyIcon();
			tray.Icon = MakeIcon();
			tray.Text = "Driftwall";
			tray.ContextMenuStrip = BuildMenu();
			// Left-click opens the same menu as right-click; the gallery is its first item.
			tray.MouseUp += delegate(object o, MouseEventArgs e)
			{
				if (e.Button == MouseButtons.Left)
				{
					MethodInfo show = typeof(NotifyIcon).GetMethod("ShowContextMenu", BindingFlags.Instance | BindingFlags.NonPublic);
					if (show != null)
					{
						show.Invoke(tray, null);
					}
				}
			};
			tray.Visible = true;
			msg = new MsgWindow(this);
			SystemEvents.SessionSwitch += OnSessionSwitch;
			ApplyAwake();
			if (!Attach())
			{
				tray.ShowBalloonTip(5000, "Driftwall", "Couldn't find the desktop window. Will keep retrying.", ToolTipIcon.Warning);
			}
			monitor = new System.Windows.Forms.Timer();
			monitor.Interval = 1000;
			monitor.Tick += delegate
			{
				Tick();
			};
			monitor.Start();
			shuffle = new System.Windows.Forms.Timer();
			shuffle.Tick += delegate
			{
				Shuffle();
			};
			ApplyShuffle();
			reloadTimer = new System.Windows.Forms.Timer();
			reloadTimer.Interval = 300;
			reloadTimer.Tick += delegate
			{
				bool flag;
				lock (changedFiles)
				{
					flag = changedFiles.Count > 0;
				}
				if (flag && DateTime.UtcNow.Ticks - Interlocked.Read(ref lastChange) > 5000000)
				{
					HotReload();
				}
			};
			reloadTimer.Start();
			watcher = new FileSystemWatcher(WallDir);
			watcher.IncludeSubdirectories = true;
			watcher.NotifyFilter = NotifyFilters.FileName | NotifyFilters.Size | NotifyFilters.LastWrite;
			FileSystemEventHandler value2 = delegate(object o, FileSystemEventArgs e)
			{
				QueueReload(e.FullPath);
			};
			watcher.Changed += value2;
			watcher.Created += value2;
			watcher.Deleted += value2;
			watcher.Renamed += delegate(object o, RenamedEventArgs e)
			{
				QueueReload(e.FullPath);
			};
			watcher.EnableRaisingEvents = true;
		}

		public string DisplayLabel(int i)
		{
			return "Monitor " + (i + 1) + ((displays.Count > i && displays[i].Screen.Primary) ? " (main)" : "");
		}

		public Wall CurrentWall(int i)
		{
			if (displays.Count <= i)
			{
				return null;
			}
			return displays[i].Wall;
		}

		public void Apply(Wall w, int monitorIndex)
		{
			if (w == null)
			{
				return;
			}
			if (Spanning && monitorIndex >= 0)
			{
				LeaveSpan();
			}
			if (monitorIndex < 0)
			{
				s.Set("wallpaper", w.Id);
				for (int i = 0; i < 8; i++)
				{
					s.Remove("wallpaper." + i);
				}
			}
			else
			{
				s.Set("wallpaper." + monitorIndex, w.Id);
			}
			foreach (Display display in displays)
			{
				if (monitorIndex < 0 || display.Index == monitorIndex)
				{
					ShowOn(display, w);
				}
			}
			Tick();
		}

		public bool SpanOn
		{
			get
			{
				return Spanning;
			}
		}

		public Rectangle DisplayBounds(int i)
		{
			return (i >= 0 && i < displays.Count) ? displays[i].Screen.Bounds : Rectangle.Empty;
		}

		public int GetTimeOffset(int i)
		{
			return Spanning ? 0 : s.GetInt("timeoffset." + i, 0);
		}

		// Per-monitor wallpapers need the single spanned scene switched off. Each monitor keeps
		// what it is showing now, so only the one being changed differs afterwards.
		private void LeaveSpan()
		{
			if (!Spanning)
			{
				return;
			}
			foreach (Display display in displays)
			{
				if (display.Wall != null)
				{
					s.Set("wallpaper." + display.Index, display.Wall.Id);
				}
			}
			s.Set("span", false);
			foreach (Display display2 in displays)
			{
				ApplySafe(display2);
				if (display2.Surface != null)
				{
					display2.Surface.SetTimeOffset(s.GetInt("timeoffset." + display2.Index, 0));
					display2.Surface.RequestFrame();
				}
			}
		}

		public void SetSpan(bool on)
		{
			if (on == Spanning)
			{
				return;
			}
			s.Set("span", on);
			foreach (Display display in displays)
			{
				ShowOn(display, WallFor(display.Index));
				ApplySafe(display);
			}
			Tick();
		}

		public void SetTimeOffset(int monitorIndex, int seconds)
		{
			if (monitorIndex < 0)
			{
				return;
			}
			if (seconds != 0)
			{
				LeaveSpan();
			}
			s.Set("timeoffset." + monitorIndex, seconds);
			foreach (Display display in displays)
			{
				if (display.Index == monitorIndex && display.Surface != null)
				{
					display.Surface.SetTimeOffset(Spanning ? 0 : seconds);
					display.Surface.RequestFrame();
				}
			}
		}

		// step 0 puts every monitor back in sync, a negative step scatters them at random.
		public void SetAllTimeOffsets(int step)
		{
			if (step != 0)
			{
				LeaveSpan();
			}
			foreach (Display display in displays)
			{
				int v = ((step < 0) ? rng.Next(20, 1800) : (display.Index * step));
				s.Set("timeoffset." + display.Index, v);
				if (display.Surface != null)
				{
					display.Surface.SetTimeOffset(Spanning ? 0 : v);
					display.Surface.RequestFrame();
				}
			}
		}

		public void ShowGallery()
		{
			if (gallery != null && !gallery.IsDisposed)
			{
				gallery.WindowState = FormWindowState.Normal;
				gallery.Activate();
			}
			else
			{
				gallery = new GalleryForm(this);
				gallery.Show();
			}
		}

		private Wall FindWall(string id)
		{
			return Walls.Find((Wall w) => w.Id == id);
		}

		private Wall WallFor(int index)
		{
			Wall wall = (Spanning ? null : FindWall(s.Get("wallpaper." + index, s.Get("wallpaper", "haunted_night"))));
			if (wall == null)
			{
				wall = FindWall(s.Get("wallpaper", "haunted_night"));
			}
			if (wall == null && Walls.Count > 0)
			{
				wall = Walls[0];
			}
			return wall;
		}

		private static string Signature()
		{
			StringBuilder stringBuilder = new StringBuilder();
			Screen[] allScreens = Screen.AllScreens;
			foreach (Screen screen in allScreens)
			{
				stringBuilder.Append(screen.DeviceName).Append(screen.Bounds).Append(';');
			}
			return stringBuilder.ToString();
		}

		private bool Attach()
		{
			if (!Desktop.Find(out parent, out insertAfter, out modernLayout))
			{
				Log.Write("desktop host not found");
				return false;
			}
			Rectangle virtualScreen = SystemInformation.VirtualScreen;
			screenSignature = Signature();
			Screen[] allScreens = Screen.AllScreens;
			for (int i = 0; i < allScreens.Length; i++)
			{
				Display display = new Display();
				display.Index = i;
				display.Screen = allScreens[i];
				Display display2 = display;
				Rectangle bounds = allScreens[i].Bounds;
				display2.Rect = ((modernLayout || parent != IntPtr.Zero) ? new Rectangle(bounds.X - virtualScreen.X, bounds.Y - virtualScreen.Y, bounds.Width, bounds.Height) : bounds);
				displays.Add(display2);
				ShowOn(display2, WallFor(i));
			}
			Restack();
			Log.Write("attached: parent=" + parent + " modern=" + modernLayout + " monitors=" + allScreens.Length);
			return true;
		}

		private void ShowOn(Display d, Wall w)
		{
			if (w == null)
			{
				return;
			}
			bool flag = w.Kind == WallKind.Video;
			if (d.Surface == null || d.Surface.Kind == WallKind.Video != flag)
			{
				if (d.Surface != null)
				{
					d.Surface.Dispose();
				}
				try
				{
					d.Surface = Surfaces.Create(w.Kind, parent, d.Rect, modernLayout && s.GetBool("layered", true), delegate(string name, string err)
					{
						Post(delegate
						{
							OnShaderError(name, err);
						});
					});
				}
				catch (Exception ex)
				{
					Log.Write("surface failed: " + ex.Message);
					d.Surface = null;
					return;
				}
				Restack();
			}
			d.Wall = w;
			d.Surface.Show(w);
			d.Surface.SetTimeOffset(Spanning ? 0 : s.GetInt("timeoffset." + d.Index, 0));
			ApplyLimits(d);
			ApplySafe(d);
		}

		private void Restack()
		{
			for (int num = displays.Count - 1; num >= 0; num--)
			{
				if (displays[num].Surface != null)
				{
					Native.SetWindowPos(displays[num].Surface.Handle, modernLayout ? insertAfter : IntPtr.Zero, 0, 0, 0, 0, 83u);
				}
			}
		}

		private void Detach()
		{
			foreach (Display display in displays)
			{
				if (display.Surface != null)
				{
					display.Surface.Dispose();
				}
			}
			displays.Clear();
		}

		private void Reattach()
		{
			Detach();
			Attach();
			iconWidth = -1;
		}

		public void OnExplorerRestart()
		{
			Later(2500, Reattach);
		}

		public void OnResume()
		{
			Later(3000, Reattach);
		}

		public void OnLayoutChanged()
		{
			layoutDirty = true;
			iconWidth = -1;
		}

		public void OnDisplayState(int state)
		{
			displayOff = state == 0;
		}

		private void Later(int ms, Action a)
		{
			System.Windows.Forms.Timer t = new System.Windows.Forms.Timer();
			t.Interval = ms;
			t.Tick += delegate
			{
				t.Stop();
				t.Dispose();
				a();
			};
			t.Start();
		}

		private void OnSessionSwitch(object sender, SessionSwitchEventArgs e)
		{
			if (e.Reason == SessionSwitchReason.SessionLock)
			{
				locked = true;
			}
			else
			{
				if (e.Reason != SessionSwitchReason.SessionUnlock)
				{
					return;
				}
				locked = false;
				Later(500, delegate
				{
					foreach (Display display in displays)
					{
						if (display.Surface != null)
						{
							display.Surface.RequestFrame();
						}
					}
				});
			}
		}

		private void Tick()
		{
			tickCount++;
			if (displays.Count == 0 || !Native.IsWindow(parent))
			{
				Reattach();
				return;
			}
			if (layoutDirty)
			{
				layoutDirty = false;
				if (Signature() != screenSignature)
				{
					Reattach();
					return;
				}
				foreach (Display display in displays)
				{
					ApplySafe(display);
				}
			}
			if (modernLayout)
			{
				List<IntPtr> list = new List<IntPtr>();
				foreach (Display display2 in displays)
				{
					if (display2.Surface != null)
					{
						list.Add(display2.Surface.Handle);
					}
				}
				if (Desktop.NeedsRestack(parent, list))
				{
					Restack();
					foreach (Display display3 in displays)
					{
						if (display3.Surface != null)
						{
							display3.Surface.RequestFrame();
						}
					}
					Log.Write("restored wallpaper layer order");
				}
			}
			if (tickCount % 15 == 0)
			{
				iconWidth = -1;
				foreach (Display display4 in displays)
				{
					ApplySafe(display4);
				}
			}
			bool flag = SystemInformation.PowerStatus.PowerLineStatus == System.Windows.Forms.PowerLineStatus.Offline;
			string text = s.Get("battery", "low");
			List<string> list2 = new List<string>();
			foreach (Display display5 in displays)
			{
				if (display5.Surface == null)
				{
					continue;
				}
				string text2 = null;
				if (s.GetBool("paused", false))
				{
					text2 = "paused";
				}
				else if (locked)
				{
					text2 = "locked";
				}
				else if (displayOff)
				{
					text2 = "display off";
				}
				else if (flag && text == "pause")
				{
					text2 = "on battery";
				}
				else if (s.GetBool("pauseCovered", true) && Desktop.CoveredFraction(display5.Screen.WorkingArea) >= 0.95f)
				{
					text2 = "covered";
				}
				if ((text2 ?? "") != display5.Reason)
				{
					Log.Write("monitor " + (display5.Index + 1) + ((text2 == null) ? ": running" : (": paused (" + text2 + ")")));
					if (text2 == null)
					{
						display5.Surface.RequestFrame();
					}
					display5.Reason = text2 ?? "";
				}
				display5.Surface.Paused = text2 != null;
				ApplyLimits(display5, flag && text == "low");
				if (display5.Wall != null && !list2.Contains(display5.Wall.Name))
				{
					list2.Add(display5.Wall.Name);
				}
			}
			string text3 = "Driftwall: " + ((list2.Count > 0) ? string.Join(", ", list2.ToArray()) : "no wallpaper");
			tray.Text = ((text3.Length > 63) ? (text3.Substring(0, 60) + "...") : text3);
		}

		private void ApplyLimits(Display d)
		{
			ApplyLimits(d, SystemInformation.PowerStatus.PowerLineStatus == System.Windows.Forms.PowerLineStatus.Offline && s.Get("battery", "low") == "low");
		}

		private void ApplyLimits(Display d, bool lowPower)
		{
			if (d.Surface != null)
			{
				int num = s.GetInt("fps", 30);
				if (d.Wall != null && d.Wall.Fps > 0)
				{
					num = Math.Min(num, d.Wall.Fps);
				}
				float num2 = (float)s.GetInt("quality", 75) / 100f;
				if (lowPower)
				{
					num = Math.Min(num, 20);
					num2 = Math.Min(num2, 0.5f);
				}
				d.Surface.SetLimits(num, num2);
			}
		}

		private void ApplySafe(Display d)
		{
			if (d.Surface == null)
			{
				return;
			}
			GLSurface gl = d.Surface as GLSurface;
			if (gl != null)
			{
				if (Spanning)
				{
					// Offsets in GL convention (y up from the bottom of the virtual desktop).
					Rectangle v = SystemInformation.VirtualScreen;
					Rectangle b = d.Screen.Bounds;
					gl.Engine.SetSpan(new float[4]
					{
						b.X - v.X,
						v.Bottom - b.Bottom,
						v.Width,
						v.Height
					});
					gl.Engine.Seed = 0f;
					d.Surface.SetSafeRect(null);
					return;
				}
				gl.Engine.SetSpan(null);
				gl.Engine.Seed = d.Index + 1;
			}
			int num = s.GetInt("safe", 2);
			if (num == 0 || d.Wall == null || !d.Wall.Safe)
			{
				d.Surface.SetSafeRect(null);
				return;
			}
			Rectangle bounds = d.Screen.Bounds;
			Rectangle workingArea = d.Screen.WorkingArea;
			int num2 = workingArea.Left - bounds.Left;
			int num3 = workingArea.Right - bounds.Left;
			int num4 = workingArea.Top - bounds.Top;
			int num5 = workingArea.Bottom - bounds.Top;
			if (num == 2 && d.Screen.Primary)
			{
				if (iconWidth < 0)
				{
					iconWidth = Desktop.IconColumnsWidth(s.GetInt("iconColumns", 0));
				}
				num2 += iconWidth;
			}
			d.Surface.SetSafeRect(new float[4]
			{
				num2,
				bounds.Height - num5,
				num3 - num2,
				num5 - num4
			});
		}

		public void Post(Action a)
		{
			lock (uiQueue)
			{
				uiQueue.Add(a);
			}
		}

		private void DrainUi()
		{
			List<Action> list;
			lock (uiQueue)
			{
				if (uiQueue.Count == 0)
				{
					return;
				}
				list = new List<Action>(uiQueue);
				uiQueue.Clear();
			}
			foreach (Action item in list)
			{
				try
				{
					item();
				}
				catch (Exception ex)
				{
					Log.Write("ui action failed: " + ex.Message);
				}
			}
		}

		private void QueueReload(string path)
		{
			lock (changedFiles)
			{
				if (!changedFiles.Contains(path))
				{
					changedFiles.Add(path);
				}
			}
			Interlocked.Exchange(ref lastChange, DateTime.UtcNow.Ticks);
		}

		private void HotReload()
		{
			List<string> list;
			lock (changedFiles)
			{
				list = new List<string>(changedFiles);
				changedFiles.Clear();
			}
			Log.Write("hot reload: " + list.Count + " change(s)");
			Walls = Library.Scan(WallDir);
			foreach (Display display in displays)
			{
				if (display.Wall == null)
				{
					continue;
				}
				bool flag = false;
				foreach (string item in list)
				{
					if (Library.Touches(display.Wall, item))
					{
						flag = true;
					}
				}
				Wall wall = FindWall(display.Wall.Id);
				if (wall != null)
				{
					if (flag)
					{
						Log.Write("reloading " + wall.Name);
						ShowOn(display, wall);
					}
					else
					{
						display.Wall = wall;
					}
				}
			}
			if (gallery != null && !gallery.IsDisposed)
			{
				gallery.Refresh(true);
			}
		}

		public string EffectiveShuffleCollection()
		{
			string result = s.Get("shuffleCollection", "");
			if (s.GetBool("halloweenOctober", true) && DateTime.Now.Month == 10 && CollectionNames.Contains("Halloween"))
			{
				result = "Halloween";
			}
			return result;
		}

		private List<Wall> Pool()
		{
			string c = EffectiveShuffleCollection();
			List<Wall> list = Walls.FindAll((Wall w) => c == "" || w.Collection == c);
			if (list.Count <= 0)
			{
				return Walls;
			}
			return list;
		}

		private void Shuffle()
		{
			List<Wall> list = Pool();
			if (list.Count != 0)
			{
				Wall wall = ((displays.Count > 0) ? displays[0].Wall : null);
				int num = 0;
				Wall wall2;
				do
				{
					wall2 = list[rng.Next(list.Count)];
				}
				while (list.Count > 1 && wall2 == wall && ++num < 20);
				Apply(wall2, -1);
			}
		}

		private void Next()
		{
			List<Wall> list = Pool();
			if (list.Count != 0)
			{
				int num = ((displays.Count > 0) ? list.IndexOf(displays[0].Wall) : (-1));
				Apply(list[(num + 1) % list.Count], -1);
			}
		}

		private void OnShaderError(string name, string err)
		{
			string text = err.Split('\n')[0];
			tray.ShowBalloonTip(6000, name + " didn't load", (text.Length > 200) ? text.Substring(0, 200) : text, ToolTipIcon.Warning);
		}

		private ToolStripMenuItem Item(string text, EventHandler click)
		{
			return new ToolStripMenuItem(text, null, click);
		}

		private ToolStripMenuItem Choice(string text, string key, string value, Action after)
		{
			ToolStripMenuItem toolStripMenuItem = new ToolStripMenuItem(text);
			toolStripMenuItem.Tag = key + "=" + value;
			toolStripMenuItem.Click += delegate
			{
				s.Set(key, value);
				if (after != null)
				{
					after();
				}
			};
			return toolStripMenuItem;
		}

		private ContextMenuStrip BuildMenu()
		{
			ContextMenuStrip contextMenuStrip = new ContextMenuStrip();
			miTitle = new ToolStripMenuItem("Driftwall");
			miTitle.Enabled = false;
			contextMenuStrip.Items.Add(miTitle);
			contextMenuStrip.Items.Add(new ToolStripSeparator());
			ToolStripMenuItem toolStripMenuItem = Item("Open gallery...", delegate
			{
				ShowGallery();
			});
			toolStripMenuItem.Font = new Font(toolStripMenuItem.Font, System.Drawing.FontStyle.Bold);
			contextMenuStrip.Items.Add(toolStripMenuItem);
			miGalleryItem = toolStripMenuItem;
			miWalls = new ToolStripMenuItem("Wallpapers");
			contextMenuStrip.Items.Add(miWalls);
			contextMenuStrip.Items.Add(Item("Next wallpaper", delegate
			{
				Next();
			}));
			contextMenuStrip.Items.Add(Item("Random wallpaper", delegate
			{
				Shuffle();
			}));
			miShuffle = new ToolStripMenuItem("Shuffle");
			int[] array = new int[5] { 0, 5, 15, 30, 60 };
			for (int num = 0; num < array.Length; num++)
			{
				int num2 = array[num];
				miShuffle.DropDownItems.Add(Choice((num2 == 0) ? "Off" : ("Every " + num2 + " minutes"), "shuffle", num2.ToString(), ApplyShuffle));
			}
			contextMenuStrip.Items.Add(miShuffle);
			miOctober = Item("Halloween all October", delegate
			{
				s.Set("halloweenOctober", !s.GetBool("halloweenOctober", true));
				ApplyShuffle();
			});
			contextMenuStrip.Items.Add(miOctober);
			contextMenuStrip.Items.Add(new ToolStripSeparator());
			miPause = Item("Pause", delegate
			{
				s.Set("paused", !s.GetBool("paused", false));
				Tick();
			});
			contextMenuStrip.Items.Add(miPause);
			miFps = new ToolStripMenuItem("Frame rate");
			int[] array2 = new int[4] { 15, 24, 30, 60 };
			for (int num3 = 0; num3 < array2.Length; num3++)
			{
				int num4 = array2[num3];
				miFps.DropDownItems.Add(Choice(num4 + " fps", "fps", num4.ToString(), delegate
				{
					foreach (Display display in displays)
					{
						ApplyLimits(display);
					}
				}));
			}
			contextMenuStrip.Items.Add(miFps);
			miQuality = new ToolStripMenuItem("Quality");
			miQuality.DropDownItems.Add(Choice("Low (50%, lightest)", "quality", "50", delegate
			{
				foreach (Display display2 in displays)
				{
					ApplyLimits(display2);
				}
			}));
			miQuality.DropDownItems.Add(Choice("Medium (75%)", "quality", "75", delegate
			{
				foreach (Display display3 in displays)
				{
					ApplyLimits(display3);
				}
			}));
			miQuality.DropDownItems.Add(Choice("Full (100%)", "quality", "100", delegate
			{
				foreach (Display display4 in displays)
				{
					ApplyLimits(display4);
				}
			}));
			contextMenuStrip.Items.Add(miQuality);
			miSafe = new ToolStripMenuItem("Keep scenes clear of");
			Action after = delegate
			{
				iconWidth = -1;
				foreach (Display display5 in displays)
				{
					ApplySafe(display5);
				}
			};
			miSafe.DropDownItems.Add(Choice("Nothing (use the whole screen)", "safe", "0", after));
			miSafe.DropDownItems.Add(Choice("Taskbar", "safe", "1", after));
			miSafe.DropDownItems.Add(Choice("Taskbar and desktop icons", "safe", "2", after));
			contextMenuStrip.Items.Add(miSafe);
			miSpan = Item("One scene across all monitors", delegate
			{
				s.Set("span", !s.GetBool("span", true));
				Reattach();
			});
			contextMenuStrip.Items.Add(miSpan);
			miCovered = Item("Pause when windows cover the desktop", delegate
			{
				s.Set("pauseCovered", !s.GetBool("pauseCovered", true));
			});
			contextMenuStrip.Items.Add(miCovered);
			miBattery = new ToolStripMenuItem("On battery");
			miBattery.DropDownItems.Add(Choice("Keep full quality", "battery", "keep", null));
			miBattery.DropDownItems.Add(Choice("Lower quality to save power", "battery", "low", null));
			miBattery.DropDownItems.Add(Choice("Pause", "battery", "pause", null));
			contextMenuStrip.Items.Add(miBattery);
			contextMenuStrip.Items.Add(new ToolStripSeparator());
			miAwake = Item("Keep screen awake", delegate
			{
				s.Set("keepAwake", !s.GetBool("keepAwake", true));
				ApplyAwake();
			});
			contextMenuStrip.Items.Add(miAwake);
			miSaver = new ToolStripMenuItem("Screensaver");
			int[] array3 = new int[6] { 0, 5, 10, 15, 30, 60 };
			foreach (int num6 in array3)
			{
				int v = num6;
				ToolStripMenuItem toolStripMenuItem2 = Item((v == 0) ? "Off" : ("After " + v + " minutes idle"), delegate
				{
					SetSaver(v);
				});
				toolStripMenuItem2.Tag = "saver=" + v;
				miSaver.DropDownItems.Add(toolStripMenuItem2);
			}
			miSaver.DropDownItems.Add(new ToolStripSeparator());
			miSaver.DropDownItems.Add(Item("Choose screensaver wallpaper...", delegate
			{
				SaverSettings.ShowDialog(appDir);
			}));
			miSaver.DropDownItems.Add(Item("Preview now", delegate
			{
				StartSaverNow();
			}));
			contextMenuStrip.Items.Add(miSaver);
			miStartup = Item("Start with Windows", delegate
			{
				SetStartup(!IsStartup());
			});
			contextMenuStrip.Items.Add(miStartup);
			miSplash = Item("Show loading screen at startup", delegate
			{
				s.Set("splash", !s.GetBool("splash", true));
			});
			contextMenuStrip.Items.Add(miSplash);
			contextMenuStrip.Items.Add(new ToolStripSeparator());
			contextMenuStrip.Items.Add(Item("Open wallpapers folder", delegate
			{
				Process.Start("explorer.exe", "\"" + WallDir + "\"");
			}));
			contextMenuStrip.Items.Add(Item("Reload wallpapers", delegate
			{
				QueueReload(Path.Combine(WallDir, "lib"));
			}));
			contextMenuStrip.Items.Add(Item("Open log", delegate
			{
				if (File.Exists(Log.FilePath))
				{
					Process.Start("notepad.exe", "\"" + Log.FilePath + "\"");
				}
			}));
			contextMenuStrip.Items.Add(Item("Exit", delegate
			{
				Quit();
			}));
			contextMenuStrip.Opening += delegate
			{
				RefreshMenu();
			};
			// Ticking a checkbox or picking a setting keeps the menu open;
			// choosing a wallpaper or a command still closes it.
			menuStrip = contextMenuStrip;
			ToolStripDropDown[] drops = new ToolStripDropDown[] { contextMenuStrip, miShuffle.DropDown, miFps.DropDown, miQuality.DropDown, miSafe.DropDown, miBattery.DropDown, miSaver.DropDown };
			foreach (ToolStripDropDown dd in drops)
			{
				dd.ItemClicked += delegate(object o, ToolStripItemClickedEventArgs e)
				{
					stayClick = IsStayItem(e.ClickedItem);
				};
				dd.Closing += delegate(object o, ToolStripDropDownClosingEventArgs e)
				{
					if (e.CloseReason == ToolStripDropDownCloseReason.ItemClicked && stayClick)
					{
						e.Cancel = true;
						contextMenuStrip.BeginInvoke((Action)RefreshMenu);
					}
				};
			}
			return contextMenuStrip;
		}

		private ContextMenuStrip menuStrip;

		private ToolStripItem miGalleryItem;

		private bool stayClick;

		private bool IsStayItem(ToolStripItem item)
		{
			if (item == null)
			{
				return false;
			}
			if (item == miSpan || item == miCovered || item == miAwake || item == miStartup || item == miSplash || item == miOctober || item == miPause)
			{
				return true;
			}
			string tag = item.Tag as string;
			return tag != null && tag.IndexOf('=') > 0;
		}

		private void RefreshMenu()
		{
			Wall wall = ((displays.Count > 0) ? displays[0].Wall : null);
			miTitle.Text = "Driftwall: " + ((wall != null) ? wall.Name : "none");
			miWalls.DropDownItems.Clear();
			foreach (string collectionName in CollectionNames)
			{
				ToolStripMenuItem toolStripMenuItem = new ToolStripMenuItem(collectionName);
				foreach (Wall wall2 in Walls)
				{
					if (!(wall2.Collection != collectionName))
					{
						Wall target = wall2;
						string text = (wall2.Name.StartsWith(collectionName + " - ") ? wall2.Name.Substring(collectionName.Length + 3) : wall2.Name);
						ToolStripMenuItem toolStripMenuItem2 = Item(text, delegate
						{
							Apply(target, -1);
						});
						toolStripMenuItem2.Checked = wall2 == wall;
						toolStripMenuItem.DropDownItems.Add(toolStripMenuItem2);
					}
				}
				miWalls.DropDownItems.Add(toolStripMenuItem);
			}
			while (miShuffle.DropDownItems.Count > 5)
			{
				miShuffle.DropDownItems.RemoveAt(5);
			}
			miShuffle.DropDownItems.Add(new ToolStripSeparator());
			miShuffle.DropDownItems.Add(Choice("From all wallpapers", "shuffleCollection", "", null));
			foreach (string collectionName2 in CollectionNames)
			{
				miShuffle.DropDownItems.Add(Choice("From " + collectionName2, "shuffleCollection", collectionName2, null));
			}
			ToolStripMenuItem[] array = new ToolStripMenuItem[5] { miShuffle, miFps, miQuality, miSafe, miBattery };
			foreach (ToolStripMenuItem toolStripMenuItem3 in array)
			{
				foreach (ToolStripItem dropDownItem in toolStripMenuItem3.DropDownItems)
				{
					ToolStripMenuItem toolStripMenuItem4 = dropDownItem as ToolStripMenuItem;
					string text2 = ((toolStripMenuItem4 != null) ? (toolStripMenuItem4.Tag as string) : null);
					if (text2 != null)
					{
						int num2 = text2.IndexOf('=');
						string text3 = text2.Substring(0, num2);
						string text4 = text2.Substring(num2 + 1);
						object obj;
						switch (text3)
						{
						default:
							obj = "";
							break;
						case "battery":
							obj = "low";
							break;
						case "safe":
							obj = "2";
							break;
						case "quality":
							obj = "75";
							break;
						case "fps":
							obj = "30";
							break;
						case "shuffle":
							obj = "0";
							break;
						}
						string def = (string)obj;
						toolStripMenuItem4.Checked = s.Get(text3, def) == text4;
					}
				}
			}
			miOctober.Checked = s.GetBool("halloweenOctober", true);
			miSpan.Checked = s.GetBool("span", true);
			miSpan.Enabled = Screen.AllScreens.Length > 1;
			miPause.Checked = s.GetBool("paused", false);
			miCovered.Checked = s.GetBool("pauseCovered", true);
			miAwake.Checked = s.GetBool("keepAwake", true);
			miStartup.Checked = IsStartup();
			miSplash.Checked = s.GetBool("splash", true);
			int num3 = SaverMinutes();
			foreach (ToolStripItem dropDownItem2 in miSaver.DropDownItems)
			{
				ToolStripMenuItem toolStripMenuItem5 = dropDownItem2 as ToolStripMenuItem;
				if (toolStripMenuItem5 != null && toolStripMenuItem5.Tag is string)
				{
					toolStripMenuItem5.Checked = (string)toolStripMenuItem5.Tag == "saver=" + num3;
				}
			}
		}

		private void ApplyShuffle()
		{
			int num = s.GetInt("shuffle", 0);
			if (num == 0 && s.GetBool("halloweenOctober", true) && DateTime.Now.Month == 10)
			{
				num = 30;
			}
			shuffle.Stop();
			if (num > 0)
			{
				shuffle.Interval = num * 60000;
				shuffle.Start();
			}
		}

		private void ApplyAwake()
		{
			if (s.GetBool("keepAwake", true))
			{
				Native.SetThreadExecutionState(2147483651u);
			}
			else
			{
				Native.SetThreadExecutionState(2147483648u);
			}
		}

		private int SaverMinutes()
		{
			string text = Registry.GetValue("HKEY_CURRENT_USER\\Control Panel\\Desktop", "SCRNSAVE.EXE", "") as string;
			string text2 = Registry.GetValue("HKEY_CURRENT_USER\\Control Panel\\Desktop", "ScreenSaveActive", "0") as string;
			if (string.IsNullOrEmpty(text) || text2 != "1" || !string.Equals(Path.GetFullPath(text), SaverPath, StringComparison.OrdinalIgnoreCase))
			{
				return 0;
			}
			int result;
			int.TryParse(Registry.GetValue("HKEY_CURRENT_USER\\Control Panel\\Desktop", "ScreenSaveTimeOut", "600") as string, out result);
			return Math.Max(1, result / 60);
		}

		private void SetSaver(int minutes)
		{
			try
			{
				if (minutes > 0)
				{
					if (!File.Exists(SaverPath))
					{
						File.Copy(System.Windows.Forms.Application.ExecutablePath, SaverPath, true);
					}
					if (s.Get("prevSaverSaved", "") != "1")
					{
						s.Set("prevSaver", (Registry.GetValue("HKEY_CURRENT_USER\\Control Panel\\Desktop", "SCRNSAVE.EXE", "") as string) ?? "");
						s.Set("prevSaverActive", (Registry.GetValue("HKEY_CURRENT_USER\\Control Panel\\Desktop", "ScreenSaveActive", "0") as string) ?? "0");
						s.Set("prevSaverTimeout", (Registry.GetValue("HKEY_CURRENT_USER\\Control Panel\\Desktop", "ScreenSaveTimeOut", "600") as string) ?? "600");
						s.Set("prevSaverSaved", "1");
					}
					Registry.SetValue("HKEY_CURRENT_USER\\Control Panel\\Desktop", "SCRNSAVE.EXE", SaverPath);
					Registry.SetValue("HKEY_CURRENT_USER\\Control Panel\\Desktop", "ScreenSaveActive", "1");
					Registry.SetValue("HKEY_CURRENT_USER\\Control Panel\\Desktop", "ScreenSaveTimeOut", (minutes * 60).ToString());
					Native.SystemParametersInfoInt(15u, (uint)(minutes * 60), IntPtr.Zero, 2u);
					Native.SystemParametersInfoInt(17u, 1u, IntPtr.Zero, 2u);
					if (s.GetBool("keepAwake", true))
					{
						s.Set("keepAwake", false);
						ApplyAwake();
						tray.ShowBalloonTip(6000, "Screensaver on", "Driftwall will start after " + minutes + " idle minutes. \"Keep screen awake\" is now off, since it would stop the screensaver from ever starting.", ToolTipIcon.Info);
					}
				}
				else
				{
					if (SaverMinutes() <= 0)
					{
						return;
					}
					string text = s.Get("prevSaver", "");
					if (text == "" || string.Equals(text, SaverPath, StringComparison.OrdinalIgnoreCase))
					{
						using (RegistryKey registryKey = Registry.CurrentUser.OpenSubKey("Control Panel\\Desktop", true))
						{
							if (registryKey != null)
							{
								registryKey.DeleteValue("SCRNSAVE.EXE", false);
							}
						}
					}
					else
					{
						Registry.SetValue("HKEY_CURRENT_USER\\Control Panel\\Desktop", "SCRNSAVE.EXE", text);
					}
					string text2 = ((text == "") ? "0" : s.Get("prevSaverActive", "0"));
					Registry.SetValue("HKEY_CURRENT_USER\\Control Panel\\Desktop", "ScreenSaveActive", text2);
					Registry.SetValue("HKEY_CURRENT_USER\\Control Panel\\Desktop", "ScreenSaveTimeOut", s.Get("prevSaverTimeout", "600"));
					Native.SystemParametersInfoInt(17u, (text2 == "1") ? 1u : 0u, IntPtr.Zero, 2u);
					s.Remove("prevSaverSaved");
				}
			}
			catch (Exception ex)
			{
				Log.Write("screensaver setting failed: " + ex.Message);
				tray.ShowBalloonTip(5000, "Driftwall", "Couldn't change the screensaver setting: " + ex.Message, ToolTipIcon.Warning);
			}
		}

		private void StartSaverNow()
		{
			string fileName = (File.Exists(SaverPath) ? SaverPath : System.Windows.Forms.Application.ExecutablePath);
			ProcessStartInfo processStartInfo = new ProcessStartInfo(fileName, "/s");
			processStartInfo.UseShellExecute = false;
			Process.Start(processStartInfo);
		}

		private static bool IsStartup()
		{
			using (RegistryKey registryKey = Registry.CurrentUser.OpenSubKey("Software\\Microsoft\\Windows\\CurrentVersion\\Run"))
			{
				return registryKey != null && registryKey.GetValue("Driftwall") != null;
			}
		}

		private static void SetStartup(bool on)
		{
			using (RegistryKey registryKey = Registry.CurrentUser.CreateSubKey("Software\\Microsoft\\Windows\\CurrentVersion\\Run"))
			{
				if (on)
				{
					registryKey.SetValue("Driftwall", "\"" + System.Windows.Forms.Application.ExecutablePath + "\"");
				}
				else
				{
					registryKey.DeleteValue("Driftwall", false);
				}
			}
		}

		private void Quit()
		{
			monitor.Stop();
			shuffle.Stop();
			watcher.EnableRaisingEvents = false;
			watcher.Dispose();
			SystemEvents.SessionSwitch -= OnSessionSwitch;
			if (gallery != null && !gallery.IsDisposed)
			{
				gallery.Close();
			}
			Detach();
			Desktop.RefreshWallpaper();
			Native.SetThreadExecutionState(2147483648u);
			tray.Visible = false;
			tray.Dispose();
			msg.DestroyHandle();
			ExitThread();
		}

		public static Icon MakeIcon()
		{
			using (Bitmap bitmap = new Bitmap(32, 32))
			{
				using (Graphics graphics = Graphics.FromImage(bitmap))
				{
					graphics.SmoothingMode = SmoothingMode.AntiAlias;
					using (System.Drawing.Drawing2D.LinearGradientBrush brush = new System.Drawing.Drawing2D.LinearGradientBrush(new Rectangle(0, 0, 32, 32), System.Drawing.Color.FromArgb(255, 255, 140, 30), System.Drawing.Color.FromArgb(255, 150, 60, 230), 45f))
					{
						graphics.FillEllipse(brush, 2, 2, 28, 28);
					}
					using (System.Drawing.Pen pen = new System.Drawing.Pen(System.Drawing.Color.FromArgb(230, 255, 255, 255), 2.5f))
					{
						graphics.DrawArc(pen, 8, 9, 16, 14, 200, 140);
					}
				}
				return Icon.FromHandle(bitmap.GetHicon());
			}
		}
	}
	internal static class Desktop
	{
		private static readonly string[] DesktopClasses = new string[2] { "Progman", "WorkerW" };

		public static bool Find(out IntPtr parent, out IntPtr insertAfter, out bool modern)
		{
			parent = IntPtr.Zero;
			insertAfter = IntPtr.Zero;
			modern = false;
			IntPtr intPtr = Native.FindWindow("Progman", null);
			if (intPtr == IntPtr.Zero)
			{
				return false;
			}
			IntPtr result;
			Native.SendMessageTimeout(intPtr, 1324u, new IntPtr(13), new IntPtr(1), 0u, 1000u, out result);
			Native.SendMessageTimeout(intPtr, 1324u, IntPtr.Zero, IntPtr.Zero, 0u, 1000u, out result);
			IntPtr intPtr2 = Native.FindWindowEx(intPtr, IntPtr.Zero, "SHELLDLL_DefView", null);
			IntPtr intPtr3 = Native.FindWindowEx(intPtr, IntPtr.Zero, "WorkerW", null);
			if (intPtr2 != IntPtr.Zero && intPtr3 != IntPtr.Zero)
			{
				modern = true;
				parent = intPtr;
				insertAfter = intPtr2;
				return true;
			}
			IntPtr worker = IntPtr.Zero;
			Native.EnumWindows(delegate(IntPtr h, IntPtr l)
			{
				if (Native.FindWindowEx(h, IntPtr.Zero, "SHELLDLL_DefView", null) != IntPtr.Zero)
				{
					worker = Native.FindWindowEx(IntPtr.Zero, h, "WorkerW", null);
				}
				return true;
			}, IntPtr.Zero);
			if (worker != IntPtr.Zero)
			{
				parent = worker;
				return true;
			}
			parent = intPtr;
			if (intPtr2 != IntPtr.Zero)
			{
				modern = true;
				insertAfter = intPtr2;
			}
			return true;
		}

		public static IntPtr DefView(IntPtr parent)
		{
			IntPtr intPtr = Native.FindWindowEx(parent, IntPtr.Zero, "SHELLDLL_DefView", null);
			if (intPtr != IntPtr.Zero)
			{
				return intPtr;
			}
			IntPtr found = IntPtr.Zero;
			Native.EnumWindows(delegate(IntPtr h, IntPtr l)
			{
				IntPtr intPtr2 = Native.FindWindowEx(h, IntPtr.Zero, "SHELLDLL_DefView", null);
				if (intPtr2 != IntPtr.Zero)
				{
					found = intPtr2;
				}
				return true;
			}, IntPtr.Zero);
			return found;
		}

		public static bool NeedsRestack(IntPtr parent, List<IntPtr> ours)
		{
			IntPtr intPtr = Native.FindWindowEx(parent, IntPtr.Zero, "SHELLDLL_DefView", null);
			if (intPtr == IntPtr.Zero)
			{
				return false;
			}
			int num = 0;
			IntPtr window = Native.GetWindow(intPtr, 2u);
			while (window != IntPtr.Zero)
			{
				if (ours.Contains(window))
				{
					num++;
				}
				else if (Native.ClassOf(window) == "WorkerW")
				{
					return num < ours.Count;
				}
				window = Native.GetWindow(window, 2u);
			}
			return false;
		}

		public static float CoveredFraction(Rectangle area)
		{
			int num = 0;
			int num2 = 0;
			for (int i = 0; i < 5; i++)
			{
				for (int j = 0; j < 7; j++)
				{
					Native.POINT p = new Native.POINT
					{
						X = area.Left + (int)(((float)j + 0.5f) / 7f * (float)area.Width),
						Y = area.Top + (int)(((float)i + 0.5f) / 5f * (float)area.Height)
					};
					IntPtr intPtr = Native.WindowFromPoint(p);
					num2++;
					if (!(intPtr == IntPtr.Zero))
					{
						IntPtr ancestor = Native.GetAncestor(intPtr, 2u);
						if (Array.IndexOf(DesktopClasses, Native.ClassOf(ancestor)) < 0)
						{
							num++;
						}
					}
				}
			}
			if (num2 != 0)
			{
				return (float)num / (float)num2;
			}
			return 0f;
		}

		public static int IconColumnsWidth(int columnsOverride)
		{
			try
			{
				IntPtr intPtr = DefView(Native.FindWindow("Progman", null));
				IntPtr intPtr2 = ((intPtr == IntPtr.Zero) ? IntPtr.Zero : Native.FindWindowEx(intPtr, IntPtr.Zero, "SysListView32", null));
				if (intPtr2 == IntPtr.Zero || !Native.IsWindowVisible(intPtr2))
				{
					return 0;
				}
				float num;
				using (Graphics graphics = Graphics.FromHwnd(IntPtr.Zero))
				{
					num = graphics.DpiX / 96f;
				}
				int num2 = -Convert.ToInt32(Registry.GetValue("HKEY_CURRENT_USER\\Control Panel\\Desktop\\WindowMetrics", "IconSpacing", -1125));
				int num3 = -Convert.ToInt32(Registry.GetValue("HKEY_CURRENT_USER\\Control Panel\\Desktop\\WindowMetrics", "IconVerticalSpacing", -1125));
				float num4 = (float)num2 / 15f * num;
				float val = (float)num3 / 15f * num;
				int num5 = columnsOverride;
				if (num5 <= 0)
				{
					int num6 = Native.SendMessage(intPtr2, 4100u, IntPtr.Zero, IntPtr.Zero).ToInt32();
					int num7 = Math.Max(1, (int)((float)Screen.PrimaryScreen.WorkingArea.Height / Math.Max(val, 1f)));
					num5 = (num6 + num7 - 1) / num7;
				}
				return (int)((float)num5 * num4 + 8f * num);
			}
			catch (Exception ex)
			{
				Log.Write("icon area: " + ex.Message);
				return 0;
			}
		}

		public static void RefreshWallpaper()
		{
			try
			{
				string text = Registry.GetValue("HKEY_CURRENT_USER\\Control Panel\\Desktop", "WallPaper", "") as string;
				if (!string.IsNullOrEmpty(text))
				{
					Native.SystemParametersInfo(20u, 0u, text, 0u);
				}
			}
			catch (Exception ex)
			{
				Log.Write("wallpaper refresh: " + ex.Message);
			}
		}
	}
	internal class WallWindow : NativeWindow
	{
		public void Create(IntPtr parent, Rectangle r, bool layered)
		{
			CreateParams createParams = new CreateParams();
			createParams.Caption = "Driftwall";
			createParams.ClassStyle = 35;
			createParams.Style = 1442840576;
			createParams.ExStyle = 0x8000000 | (layered ? 524288 : 0);
			createParams.Parent = parent;
			createParams.X = r.X;
			createParams.Y = r.Y;
			createParams.Width = r.Width;
			createParams.Height = r.Height;
			CreateHandle(createParams);
			if (layered)
			{
				Native.SetLayeredWindowAttributes(base.Handle, 0u, byte.MaxValue, 2u);
			}
		}

		protected override void WndProc(ref Message m)
		{
			if (m.Msg == 20)
			{
				m.Result = new IntPtr(1);
			}
			else if (m.Msg == 132)
			{
				m.Result = new IntPtr(-1);
			}
			else
			{
				base.WndProc(ref m);
			}
		}
	}
	internal class MsgWindow : NativeWindow
	{
		public const string Caption = "Driftwall.MessageWindow";

		public const int WM_SHOW_GALLERY = 32836;

		private readonly App app;

		private readonly uint taskbarCreated;

		public MsgWindow(App app)
		{
			this.app = app;
			CreateHandle(new CreateParams
			{
				Caption = "Driftwall.MessageWindow"
			});
			taskbarCreated = Native.RegisterWindowMessage("TaskbarCreated");
			Guid g = new Guid("6fe69556-704a-47a0-8f24-c28d936fda47");
			Native.RegisterPowerSettingNotification(base.Handle, ref g, 0);
		}

		protected override void WndProc(ref Message m)
		{
			if (taskbarCreated != 0 && m.Msg == (int)taskbarCreated)
			{
				app.OnExplorerRestart();
			}
			else if (m.Msg == 32836)
			{
				app.ShowGallery();
			}
			else if (m.Msg == 536 && m.WParam.ToInt64() == 32787 && m.LParam != IntPtr.Zero)
			{
				app.OnDisplayState(Marshal.ReadInt32(m.LParam, 20));
			}
			else if (m.Msg == 126 || m.Msg == 736 || m.Msg == 26)
			{
				app.OnLayoutChanged();
			}
			else if (m.Msg == 536 && m.WParam.ToInt64() == 7)
			{
				app.OnResume();
			}
			base.WndProc(ref m);
		}
	}
	internal class Engine
	{
		private readonly IntPtr hwnd;

		private readonly object gate = new object();

		private Thread thread;

		private volatile bool running;

		private volatile bool frameRequested;

		private Scene pending;

		private float[] safeRect;

		private float[] span;

		// Seconds added to this monitor's clock so each screen can run at its own point in time.
		public double TimeOffset;

		// Per-monitor seed for scenes (dw_Seed): 0 when spanned, monitor index + 1 otherwise, so
		// scenes that lay themselves out from screen position still differ screen to screen.
		public volatile float Seed;

		// Shared by every monitor so a spanned scene stays in step across the seams.
		private static readonly Stopwatch SharedClock = Stopwatch.StartNew();

		public volatile int Width;

		public volatile int Height;

		public volatile int Fps = 30;

		public volatile float Scale = 0.75f;

		public volatile bool Paused;

		public volatile bool Interactive = true;

		public Action<string, string> Error;

		public Engine(IntPtr hwnd, int width, int height)
		{
			this.hwnd = hwnd;
			Width = width;
			Height = height;
		}

		public void Start()
		{
			running = true;
			thread = new Thread(Loop);
			thread.IsBackground = true;
			thread.Name = "Driftwall render";
			thread.Start();
		}

		public void Stop()
		{
			running = false;
			if (thread != null && !thread.Join(3000))
			{
				Log.Write("render thread did not stop in time");
			}
			thread = null;
		}

		public void RequestFrame()
		{
			frameRequested = true;
		}

		public void SetScene(Scene s)
		{
			lock (gate)
			{
				pending = s;
			}
		}

		public void SetSafeRect(float[] r)
		{
			lock (gate)
			{
				safeRect = r;
			}
			frameRequested = true;
		}

		// {x, y-from-bottom, canvasWidth, canvasHeight} of this monitor inside the whole
		// desktop, or null to draw the scene for this monitor alone.
		public void SetSpan(float[] r)
		{
			lock (gate)
			{
				span = r;
			}
			frameRequested = true;
		}

		private static bool DesktopHasFocus()
		{
			string text = Native.ClassOf(Native.GetForegroundWindow());
			if (!(text == "Progman"))
			{
				return text == "WorkerW";
			}
			return true;
		}

		private void Loop()
		{
			Renderer renderer = new Renderer();
			try
			{
				renderer.Init(hwnd);
				Log.Write("GL: " + renderer.GLInfo);
			}
			catch (Exception ex)
			{
				Log.Write("GL init failed: " + ex.Message);
				if (Error != null)
				{
					Error("OpenGL", ex.Message);
				}
				renderer.Dispose();
				return;
			}
			IntPtr intPtr = Native.CreateWaitableTimerExW(IntPtr.Zero, null, 2u, 2031619u);
			Stopwatch stopwatch = Stopwatch.StartNew();
			double num = 0.0;
			double num2 = 0.0;
			double num3 = 0.0;
			int num4 = 0;
			bool flag = false;
			bool flag2 = false;
			float[] array = new float[4];
			while (running)
			{
				Scene scene;
				float[] array2;
				float[] array3;
				lock (gate)
				{
					scene = pending;
					pending = null;
					array2 = safeRect;
					array3 = span;
				}
				if (scene != null)
				{
					string text = renderer.Load(scene);
					if (text != null)
					{
						Log.Write("compile failed for " + scene.Name + ": " + text);
						if (Error != null)
						{
							Error(scene.Name, text);
						}
					}
					num4 = 0;
					flag = true;
				}
				if (frameRequested)
				{
					frameRequested = false;
					flag = true;
				}
				double totalSeconds = stopwatch.Elapsed.TotalSeconds;
				if (Paused && !flag)
				{
					Thread.Sleep(150);
					num2 = (num3 = stopwatch.Elapsed.TotalSeconds);
					continue;
				}
				flag = false;
				int num5 = Math.Max(1, Fps);
				double num6 = totalSeconds - num2;
				num2 = totalSeconds;
				if (num6 <= 0.0 || num6 > 0.25)
				{
					num6 = 1.0 / (double)num5;
				}
				num += num6;
				Native.POINT p;
				Native.RECT r;
				if (Native.GetCursorPos(out p) && Native.GetWindowRect(hwnd, out r))
				{
					float num7 = p.X - r.Left;
					float num8 = r.Bottom - p.Y;
					array[0] = num7;
					array[1] = num8;
					bool flag3 = Interactive && (Native.GetAsyncKeyState(1) & 0x8000) != 0 && DesktopHasFocus() && p.X >= r.Left && p.X < r.Right && p.Y >= r.Top && p.Y < r.Bottom;
					if (flag3 && !flag2)
					{
						array[2] = num7;
						array[3] = num8;
					}
					else if (!flag3 && flag2)
					{
						array[2] = 0f - Math.Abs(array[2]);
						array[3] = 0f - Math.Abs(array[3]);
					}
					flag2 = flag3;
				}
				try
				{
					double t = ((array3 != null) ? SharedClock.Elapsed.TotalSeconds : (num + TimeOffset));
					renderer.Seed = (array3 != null) ? 0f : Seed;
					renderer.Render(Width, Height, Scale, (float)(t % 14400.0), (float)num6, num5, num4++, array, array2, true, array3);
				}
				catch (Exception ex2)
				{
					Log.Write("render error: " + ex2.Message);
					Thread.Sleep(1000);
				}
				num3 += 1.0 / (double)num5;
				double num9 = num3 - stopwatch.Elapsed.TotalSeconds;
				if (num9 < -0.1)
				{
					num3 = stopwatch.Elapsed.TotalSeconds;
				}
				else if (num9 > 0.0)
				{
					Wait(intPtr, num9);
				}
			}
			renderer.Dispose();
			if (intPtr != IntPtr.Zero)
			{
				Native.CloseHandle(intPtr);
			}
		}

		private static void Wait(IntPtr timer, double seconds)
		{
			if (timer == IntPtr.Zero)
			{
				Thread.Sleep(Math.Max(1, (int)(seconds * 1000.0)));
				return;
			}
			long due = -(long)(seconds * 10000000.0);
			if (Native.SetWaitableTimer(timer, ref due, 0, IntPtr.Zero, IntPtr.Zero, false))
			{
				Native.WaitForSingleObject(timer, 1000u);
			}
			else
			{
				Thread.Sleep(Math.Max(1, (int)(seconds * 1000.0)));
			}
		}
	}
	internal class GalleryForm : Form
	{
		private const int TW = 300;

		private const int TH = 169;

		private static readonly System.Drawing.Color Back = System.Drawing.Color.FromArgb(24, 22, 30);

		private static readonly System.Drawing.Color Tile = System.Drawing.Color.FromArgb(38, 35, 48);

		private static readonly System.Drawing.Color Accent = System.Drawing.Color.FromArgb(240, 140, 40);

		private readonly App app;

		private readonly FlowLayoutPanel flow;

		private readonly System.Windows.Forms.ComboBox filter;

		private int targetIdx = -1;

		private System.Windows.Forms.Panel strip;

		private MonitorTile allTile;

		private readonly List<MonitorTile> monTiles = new List<MonitorTile>();

		private System.Windows.Forms.CheckBox spanBox;

		private bool syncingSpan;

		private readonly System.Windows.Forms.Label status;

		private readonly string cacheDir;

		private readonly Dictionary<string, System.Windows.Forms.Panel> tiles = new Dictionary<string, System.Windows.Forms.Panel>();

		private readonly Dictionary<string, PictureBox> pics = new Dictionary<string, PictureBox>();

		private readonly Queue<Wall> queue = new Queue<Wall>();

		private readonly object gate = new object();

		private Thread worker;

		private volatile bool closing;

		private int TargetIndex
		{
			get
			{
				return targetIdx;
			}
		}

		public GalleryForm(App app)
		{
			GalleryForm galleryForm = this;
			this.app = app;
			cacheDir = Path.Combine(Path.GetDirectoryName(app.WallDir), "cache");
			Directory.CreateDirectory(cacheDir);
			Text = "Driftwall Gallery";
			base.Icon = App.MakeIcon();
			BackColor = Back;
			ForeColor = System.Drawing.Color.White;
			Font = new Font("Segoe UI", 10f);
			base.ClientSize = new System.Drawing.Size(1040, 740);
			MinimumSize = new System.Drawing.Size(420, 320);
			base.StartPosition = FormStartPosition.CenterScreen;
			FlowLayoutPanel flowLayoutPanel = new FlowLayoutPanel
			{
				Dock = DockStyle.Top,
				Height = 46,
				Padding = new Padding(10, 9, 10, 0),
				BackColor = System.Drawing.Color.FromArgb(32, 30, 40)
			};
			flowLayoutPanel.Controls.Add(new System.Windows.Forms.Label
			{
				Text = "Show",
				AutoSize = true,
				Margin = new Padding(0, 5, 6, 0)
			});
			filter = new System.Windows.Forms.ComboBox
			{
				DropDownStyle = ComboBoxStyle.DropDownList,
				Width = 180,
				Margin = new Padding(0, 1, 18, 0)
			};
			filter.Items.Add("All wallpapers");
			foreach (string collectionName in app.CollectionNames)
			{
				filter.Items.Add(collectionName);
			}
			filter.SelectedIndex = 0;
			filter.SelectedIndexChanged += delegate
			{
				Refresh(false);
			};
			flowLayoutPanel.Controls.Add(filter);
			System.Windows.Forms.Button button = new System.Windows.Forms.Button
			{
				Text = "Open folder",
				AutoSize = true,
				FlatStyle = FlatStyle.Flat,
				Margin = new Padding(0, 0, 18, 0)
			};
			button.Click += delegate
			{
				Process.Start("explorer.exe", "\"" + app.WallDir + "\"");
			};
			flowLayoutPanel.Controls.Add(button);
			status = new System.Windows.Forms.Label
			{
				AutoSize = true,
				ForeColor = System.Drawing.Color.FromArgb(170, 165, 185),
				Margin = new Padding(0, 5, 0, 0)
			};
			flowLayoutPanel.Controls.Add(status);
			flow = new FlowLayoutPanel
			{
				Dock = DockStyle.Fill,
				AutoScroll = true,
				Padding = new Padding(10),
				BackColor = Back
			};
			base.Controls.Add(flow);
			base.Controls.Add(flowLayoutPanel);
			base.Controls.Add(BuildStrip());
			Refresh(false);
			worker = new Thread(RenderThumbnails)
			{
				IsBackground = true,
				Name = "Driftwall thumbnails"
			};
			worker.Start();
		}

		public void Refresh(bool rescan)
		{
			if (base.InvokeRequired)
			{
				BeginInvoke((Action)delegate
				{
					Refresh(rescan);
				});
				return;
			}
			string text = ((filter.SelectedIndex <= 0) ? null : ((string)filter.SelectedItem));
			flow.SuspendLayout();
			flow.Controls.Clear();
			int num = 0;
			foreach (string collectionName in app.CollectionNames)
			{
				if (text != null && collectionName != text)
				{
					continue;
				}
				System.Windows.Forms.Label label = new System.Windows.Forms.Label();
				label.Text = collectionName;
				label.AutoSize = false;
				label.Width = flow.ClientSize.Width - 40;
				label.Height = 34;
				label.Font = new Font("Segoe UI Semibold", 13f);
				label.ForeColor = System.Drawing.Color.FromArgb(235, 225, 245);
				label.Margin = new Padding(6, (num == 0) ? 2 : 14, 6, 0);
				label.TextAlign = ContentAlignment.BottomLeft;
				System.Windows.Forms.Label label2 = label;
				flow.Controls.Add(label2);
				flow.SetFlowBreak(label2, true);
				foreach (Wall wall in app.Walls)
				{
					if (!(wall.Collection != collectionName))
					{
						flow.Controls.Add(TileFor(wall, rescan));
						num++;
					}
				}
				System.Windows.Forms.Control control = flow.Controls[flow.Controls.Count - 1];
				flow.SetFlowBreak(control, true);
			}
			flow.ResumeLayout();
			status.Text = num + " wallpapers  ·  click to apply to the selected monitor";
			Highlight();
		}

		private System.Windows.Forms.Panel TileFor(Wall w, bool rescan)
		{
			System.Windows.Forms.Panel value;
			if (tiles.TryGetValue(w.Id, out value) && !rescan)
			{
				return value;
			}
			if (value != null)
			{
				value.Dispose();
			}
			System.Windows.Forms.Panel panel = new System.Windows.Forms.Panel();
			panel.Width = 316;
			panel.Height = 213;
			panel.Margin = new Padding(6);
			panel.BackColor = Tile;
			panel.Cursor = Cursors.Hand;
			value = panel;
			PictureBox pictureBox = new PictureBox();
			pictureBox.Left = 8;
			pictureBox.Top = 8;
			pictureBox.Width = 300;
			pictureBox.Height = 169;
			pictureBox.SizeMode = PictureBoxSizeMode.Zoom;
			pictureBox.BackColor = System.Drawing.Color.Black;
			PictureBox pictureBox2 = pictureBox;
			string text = (w.Name.StartsWith(w.Collection + " - ") ? w.Name.Substring(w.Collection.Length + 3) : w.Name);
			System.Windows.Forms.Label label = new System.Windows.Forms.Label();
			label.Left = 8;
			label.Top = 181;
			label.Width = 300;
			label.Height = 24;
			label.Text = text + ((w.Kind == WallKind.Video) ? "  (video)" : ((w.Kind == WallKind.Gif) ? "  (GIF)" : ""));
			label.AutoEllipsis = true;
			System.Windows.Forms.Label label2 = label;
			value.Controls.Add(pictureBox2);
			value.Controls.Add(label2);
			EventHandler value2 = delegate
			{
				app.Apply(w, TargetIndex);
				Highlight();
			};
			value.Click += value2;
			pictureBox2.Click += value2;
			label2.Click += value2;
			tiles[w.Id] = value;
			pics[w.Id] = pictureBox2;
			string text2 = CachePath(w);
			if (text2 != null && File.Exists(text2))
			{
				try
				{
					using (Bitmap original = new Bitmap(text2))
					{
						pictureBox2.Image = new Bitmap(original);
					}
				}
				catch (Exception)
				{
					Enqueue(w);
				}
			}
			else
			{
				Enqueue(w);
			}
			return value;
		}

		private void Highlight()
		{
			Wall wall = app.CurrentWall(Math.Max(0, TargetIndex));
			foreach (KeyValuePair<string, System.Windows.Forms.Panel> tile in tiles)
			{
				tile.Value.BackColor = ((wall != null && tile.Key == wall.Id) ? Accent : Tile);
			}
			RefreshStrip();
		}

		public System.Drawing.Image ThumbFor(string id)
		{
			PictureBox value;
			return (pics.TryGetValue(id, out value) && !value.IsDisposed) ? value.Image : null;
		}

		public void AfterApply()
		{
			Highlight();
		}

		// One tile per monitor in a row; click one for a pop-out picker.
		private System.Windows.Forms.Control BuildStrip()
		{
			strip = new System.Windows.Forms.Panel
			{
				Dock = DockStyle.Top,
				Height = 128,
				BackColor = System.Drawing.Color.FromArgb(28, 26, 36)
			};
			int n = app.DisplayCount;
			allTile = new MonitorTile
			{
				Index = -1,
				Left = 12,
				Top = 12,
				Width = 156,
				Height = 104,
				Title = "All monitors",
				Sub = "one wallpaper on every screen"
			};
			allTile.Click += delegate
			{
				OpenPicker(allTile);
			};
			strip.Controls.Add(allTile);
			int right = 188;
			for (int j = 0; j < n; j++)
			{
				MonitorTile m = new MonitorTile
				{
					Index = j,
					Left = 188 + j * 146,
					Top = 12,
					Width = 138,
					Height = 104
				};
				m.Click += delegate
				{
					OpenPicker(m);
				};
				strip.Controls.Add(m);
				monTiles.Add(m);
				right = Math.Max(right, m.Right);
			}
			spanBox = new System.Windows.Forms.CheckBox
			{
				Text = "One scene across all monitors",
				AutoSize = true,
				Left = right + 24,
				Top = 34,
				ForeColor = System.Drawing.Color.White,
				Enabled = n > 1
			};
			spanBox.CheckedChanged += delegate
			{
				if (!syncingSpan)
				{
					app.SetSpan(spanBox.Checked);
					Highlight();
				}
			};
			strip.Controls.Add(spanBox);
			strip.Controls.Add(new System.Windows.Forms.Label
			{
				Text = "Choosing something for one monitor" + Environment.NewLine + "turns this off automatically.",
				AutoSize = true,
				Left = right + 34,
				Top = 62,
				ForeColor = System.Drawing.Color.FromArgb(150, 145, 165),
				Font = new Font("Segoe UI", 8.5f)
			});
			return strip;
		}

		private void RefreshStrip()
		{
			if (strip == null || strip.IsDisposed)
			{
				return;
			}
			allTile.Selected = targetIdx == -1;
			allTile.Sub = app.SpanOn ? "one scene across all screens" : "one wallpaper on every screen";
			allTile.Invalidate();
			foreach (MonitorTile m in monTiles)
			{
				Wall w = app.CurrentWall(m.Index);
				m.Title = app.DisplayLabel(m.Index);
				m.Sub = (w == null) ? "" : (w.Name.StartsWith(w.Collection + " - ") ? w.Name.Substring(w.Collection.Length + 3) : w.Name);
				m.Thumb = (w == null) ? null : ThumbFor(w.Id);
				m.Offset = app.GetTimeOffset(m.Index);
				m.Selected = targetIdx == m.Index;
				m.Invalidate();
			}
			syncingSpan = true;
			spanBox.Checked = app.SpanOn;
			syncingSpan = false;
		}

		private void OpenPicker(MonitorTile t)
		{
			targetIdx = t.Index;
			Highlight();
			PickerForm picker = new PickerForm(app, this, t.Index, t.PointToScreen(new System.Drawing.Point(0, t.Height + 6)));
			picker.Show(this);
		}

		private string CachePath(Wall w)
		{
			try
			{
				long num = File.GetLastWriteTimeUtc(w.FilePath).Ticks;
				string text = Library.ImageFor(w);
				if (text != null)
				{
					num ^= File.GetLastWriteTimeUtc(text).Ticks;
				}
				return Path.Combine(cacheDir, w.Id + "_" + num.ToString("x") + ".png");
			}
			catch (IOException)
			{
				return null;
			}
		}

		private void Enqueue(Wall w)
		{
			lock (gate)
			{
				queue.Enqueue(w);
				Monitor.Pulse(gate);
			}
		}

		private void RenderThumbnails()
		{
			NativeWindow nativeWindow = null;
			Renderer renderer = null;
			try
			{
				while (!closing)
				{
					Wall wall;
					lock (gate)
					{
						while (queue.Count == 0 && !closing)
						{
							Monitor.Wait(gate, 500);
						}
						if (closing)
						{
							break;
						}
						wall = queue.Dequeue();
					}
					Bitmap bitmap = null;
					try
					{
						if (wall.Kind == WallKind.Video)
						{
							bitmap = Placeholder(wall.Name, "video");
						}
						else if (wall.Kind == WallKind.Gif)
						{
							using (System.Drawing.Image img = System.Drawing.Image.FromFile(wall.FilePath))
							{
								bitmap = Fit(img);
							}
						}
						else
						{
							if (renderer == null)
							{
								nativeWindow = new NativeWindow();
								CreateParams createParams = new CreateParams();
								createParams.ClassStyle = 32;
								createParams.Style = int.MinValue;
								createParams.Width = 300;
								createParams.Height = 169;
								CreateParams cp = createParams;
								nativeWindow.CreateHandle(cp);
								renderer = new Renderer();
								renderer.Init(nativeWindow.Handle);
							}
							string text = renderer.Load(Library.Build(wall));
							bitmap = ((text == null) ? renderer.Snapshot(300, 169, 7f) : Placeholder(wall.Name, "didn't compile"));
						}
						string text2 = CachePath(wall);
						if (text2 != null)
						{
							bitmap.Save(text2, ImageFormat.Png);
						}
					}
					catch (Exception ex)
					{
						Log.Write("thumbnail " + wall.Id + ": " + ex.Message);
						bitmap = Placeholder(wall.Name, "no preview");
					}
					Bitmap result = bitmap;
					string id = wall.Id;
					if (closing || !base.IsHandleCreated)
					{
						continue;
					}
					BeginInvoke((Action)delegate
					{
						PictureBox value;
						if (pics.TryGetValue(id, out value) && !value.IsDisposed)
						{
							value.Image = result;
							RefreshStrip();
						}
					});
				}
			}
			catch (Exception ex2)
			{
				Log.Write("thumbnail thread: " + ex2.Message);
			}
			finally
			{
				if (renderer != null)
				{
					renderer.Dispose();
				}
				if (nativeWindow != null)
				{
					nativeWindow.DestroyHandle();
				}
			}
		}

		private static Bitmap Fit(System.Drawing.Image img)
		{
			Bitmap bitmap = new Bitmap(300, 169);
			using (Graphics graphics = Graphics.FromImage(bitmap))
			{
				graphics.InterpolationMode = InterpolationMode.HighQualityBicubic;
				float num = Math.Max(300f / (float)img.Width, 169f / (float)img.Height);
				graphics.DrawImage(img, (300f - (float)img.Width * num) / 2f, (169f - (float)img.Height * num) / 2f, (float)img.Width * num, (float)img.Height * num);
				return bitmap;
			}
		}

		private static Bitmap Placeholder(string name, string note)
		{
			Bitmap bitmap = new Bitmap(300, 169);
			using (Graphics graphics = Graphics.FromImage(bitmap))
			{
				using (System.Drawing.Drawing2D.LinearGradientBrush brush = new System.Drawing.Drawing2D.LinearGradientBrush(new Rectangle(0, 0, 300, 169), System.Drawing.Color.FromArgb(60, 40, 90), System.Drawing.Color.FromArgb(20, 18, 30), 60f))
				{
					using (Font font = new Font("Segoe UI", 13f, System.Drawing.FontStyle.Bold))
					{
						using (Font font2 = new Font("Segoe UI", 10f))
						{
							graphics.FillRectangle(brush, 0, 0, 300, 169);
							graphics.TextRenderingHint = TextRenderingHint.AntiAlias;
							graphics.DrawString(name, font, System.Drawing.Brushes.White, new RectangleF(12f, 60f, 276f, 40f));
							graphics.DrawString(note, font2, System.Drawing.Brushes.Silver, new RectangleF(12f, 100f, 276f, 30f));
							return bitmap;
						}
					}
				}
			}
		}

		protected override void OnFormClosed(FormClosedEventArgs e)
		{
			closing = true;
			lock (gate)
			{
				Monitor.PulseAll(gate);
			}
			base.OnFormClosed(e);
		}
	}
	internal class MonitorTile : System.Windows.Forms.Control
	{
		public int Index;

		public string Title = "";

		public string Sub = "";

		public System.Drawing.Image Thumb;

		public int Offset;

		public bool Selected;

		public MonitorTile()
		{
			SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.UserPaint | ControlStyles.ResizeRedraw, true);
			Cursor = Cursors.Hand;
		}

		protected override void OnPaint(PaintEventArgs e)
		{
			Graphics g = e.Graphics;
			g.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
			g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.ClearTypeGridFit;
			Rectangle r = new Rectangle(0, 0, Width - 1, Height - 1);
			g.Clear(System.Drawing.Color.FromArgb(28, 26, 36));
			if (Thumb != null && Index >= 0)
			{
				g.DrawImage(Thumb, r);
			}
			else
			{
				using (System.Drawing.Drawing2D.LinearGradientBrush br = new System.Drawing.Drawing2D.LinearGradientBrush(r, System.Drawing.Color.FromArgb(70, 50, 105), System.Drawing.Color.FromArgb(30, 28, 44), 60f))
				{
					g.FillRectangle(br, r);
				}
			}
			using (SolidBrush shade = new SolidBrush(System.Drawing.Color.FromArgb(185, 12, 10, 18)))
			{
				g.FillRectangle(shade, 0, Height - 40, Width, 40);
			}
			using (Font f1 = new Font("Segoe UI Semibold", 9.5f))
			{
				using (Font f2 = new Font("Segoe UI", 8.5f))
				{
					g.DrawString(Title, f1, System.Drawing.Brushes.White, new RectangleF(7f, Height - 39f, Width - 12f, 18f));
					using (StringFormat sf = new StringFormat { Trimming = StringTrimming.EllipsisCharacter, FormatFlags = StringFormatFlags.NoWrap })
					{
						g.DrawString(Sub, f2, System.Drawing.Brushes.Gainsboro, new RectangleF(7f, Height - 21f, Width - 12f, 17f), sf);
					}
					if (Index >= 0 && Offset != 0)
					{
						string o = (Offset >= 3600) ? ("+" + (Offset / 3600) + "h") : ((Offset >= 60) ? ("+" + (Offset / 60) + "m") : ("+" + Offset + "s"));
						SizeF sz = g.MeasureString(o, f2);
						g.FillRectangle(System.Drawing.Brushes.Black, Width - sz.Width - 10f, 5f, sz.Width + 6f, sz.Height);
						g.DrawString(o, f2, System.Drawing.Brushes.Orange, Width - sz.Width - 7f, 5f);
					}
				}
			}
			using (System.Drawing.Pen p = new System.Drawing.Pen(Selected ? System.Drawing.Color.FromArgb(240, 140, 40) : System.Drawing.Color.FromArgb(90, 85, 110), Selected ? 3f : 1f))
			{
				g.DrawRectangle(p, r);
			}
		}
	}

	internal class PickerForm : Form
	{
		private static readonly System.Drawing.Color Back = System.Drawing.Color.FromArgb(24, 22, 30);

		private static readonly System.Drawing.Color TileBack = System.Drawing.Color.FromArgb(38, 35, 48);

		private static readonly System.Drawing.Color Accent = System.Drawing.Color.FromArgb(240, 140, 40);

		private readonly App app;

		private readonly GalleryForm owner;

		private readonly int index;

		private readonly List<System.Windows.Forms.Button> timeButtons = new List<System.Windows.Forms.Button>();

		private readonly int[] timeValues;

		private bool closing;

		public PickerForm(App app, GalleryForm owner, int index, System.Drawing.Point at)
		{
			this.app = app;
			this.owner = owner;
			this.index = index;
			FormBorderStyle = FormBorderStyle.None;
			ShowInTaskbar = false;
			StartPosition = FormStartPosition.Manual;
			BackColor = Accent;
			ForeColor = System.Drawing.Color.White;
			Font = new Font("Segoe UI", 10f);
			Padding = new Padding(2);
			Size = new System.Drawing.Size(780, 560);
			Rectangle wa = Screen.FromPoint(at).WorkingArea;
			Location = new System.Drawing.Point(Math.Max(wa.Left, Math.Min(at.X, wa.Right - Width)), Math.Max(wa.Top, Math.Min(at.Y, wa.Bottom - Height)));

			System.Windows.Forms.Panel body = new System.Windows.Forms.Panel { Dock = DockStyle.Fill, BackColor = Back };
			System.Windows.Forms.Label head = new System.Windows.Forms.Label
			{
				Dock = DockStyle.Top,
				Height = 40,
				Text = (index < 0) ? "  All monitors: pick a wallpaper" : ("  " + app.DisplayLabel(index) + ": pick a wallpaper"),
				Font = new Font("Segoe UI Semibold", 12f),
				TextAlign = ContentAlignment.MiddleLeft,
				BackColor = System.Drawing.Color.FromArgb(32, 30, 40)
			};
			System.Windows.Forms.Button close = new System.Windows.Forms.Button
			{
				Text = "Close",
				FlatStyle = FlatStyle.Flat,
				Width = 76,
				Height = 32,
				Left = 690,
				Top = 3,
				Font = new Font("Segoe UI", 9f),
				BackColor = TileBack
			};
			close.Click += delegate
			{
				Close();
			};
			head.Controls.Add(close);

			FlowLayoutPanel flow = new FlowLayoutPanel { Dock = DockStyle.Fill, AutoScroll = true, Padding = new Padding(8), BackColor = Back };
			Wall current = app.CurrentWall(Math.Max(0, index));
			bool first = true;
			foreach (string coll in app.CollectionNames)
			{
				System.Windows.Forms.Label l = new System.Windows.Forms.Label
				{
					Text = coll,
					AutoSize = false,
					Width = 720,
					Height = 28,
					Font = new Font("Segoe UI Semibold", 11f),
					ForeColor = System.Drawing.Color.FromArgb(235, 225, 245),
					TextAlign = ContentAlignment.BottomLeft,
					Margin = new Padding(4, first ? 0 : 10, 4, 0)
				};
				first = false;
				flow.Controls.Add(l);
				flow.SetFlowBreak(l, true);
				System.Windows.Forms.Control last = l;
				foreach (Wall w in app.Walls)
				{
					if (w.Collection != coll)
					{
						continue;
					}
					Wall wall = w;
					System.Windows.Forms.Panel tile = new System.Windows.Forms.Panel
					{
						Width = 172,
						Height = 128,
						Margin = new Padding(4),
						Cursor = Cursors.Hand,
						BackColor = (current != null && current.Id == w.Id) ? Accent : TileBack
					};
					PictureBox pic = new PictureBox
					{
						Left = 4,
						Top = 4,
						Width = 164,
						Height = 92,
						SizeMode = PictureBoxSizeMode.Zoom,
						BackColor = System.Drawing.Color.Black,
						Image = owner.ThumbFor(w.Id)
					};
					string nm = w.Name.StartsWith(w.Collection + " - ") ? w.Name.Substring(w.Collection.Length + 3) : w.Name;
					System.Windows.Forms.Label lab = new System.Windows.Forms.Label { Left = 4, Top = 99, Width = 164, Height = 24, Text = nm, AutoEllipsis = true };
					tile.Controls.Add(pic);
					tile.Controls.Add(lab);
					EventHandler pick = delegate
					{
						app.Apply(wall, index);
						owner.AfterApply();
						Close();
					};
					tile.Click += pick;
					pic.Click += pick;
					lab.Click += pick;
					flow.Controls.Add(tile);
					last = tile;
				}
				flow.SetFlowBreak(last, true);
			}

			System.Windows.Forms.Panel foot = new System.Windows.Forms.Panel { Dock = DockStyle.Bottom, Height = 82, BackColor = System.Drawing.Color.FromArgb(32, 30, 40) };
			string[] names;
			if (index < 0)
			{
				names = new string[] { "All in sync", "Stagger +30 s", "Stagger +2 min", "Randomize" };
				timeValues = new int[] { 0, 30, 120, -1 };
			}
			else
			{
				names = new string[] { "In sync", "+30 s", "+2 min", "+10 min", "+1 hr", "Random" };
				timeValues = new int[] { 0, 30, 120, 600, 3600, -1 };
			}
			foot.Controls.Add(new System.Windows.Forms.Label
			{
				AutoSize = true,
				Left = 12,
				Top = 8,
				Text = (index < 0) ? "Start time: how far apart the monitors run (each animation is shifted ahead)" : "Start time on this monitor: shift its animation ahead of the others"
			});
			int x = 12;
			for (int i = 0; i < names.Length; i++)
			{
				int v = timeValues[i];
				System.Windows.Forms.Button b = new System.Windows.Forms.Button
				{
					Text = names[i],
					FlatStyle = FlatStyle.Flat,
					Left = x,
					Top = 38,
					Width = (names[i].Length > 10) ? 130 : 96,
					Height = 32,
					BackColor = TileBack
				};
				x += b.Width + 8;
				b.Click += delegate
				{
					if (index < 0)
					{
						app.SetAllTimeOffsets(v);
					}
					else
					{
						app.SetTimeOffset(index, (v < 0) ? new Random().Next(20, 1800) : v);
					}
					owner.AfterApply();
					MarkTime();
				};
				foot.Controls.Add(b);
				timeButtons.Add(b);
			}
			MarkTime();

			body.Controls.Add(flow);
			body.Controls.Add(foot);
			body.Controls.Add(head);
			Controls.Add(body);
		}

		private void MarkTime()
		{
			if (index < 0)
			{
				return;
			}
			int cur = app.GetTimeOffset(index);
			for (int i = 0; i < timeButtons.Count; i++)
			{
				timeButtons[i].BackColor = (timeValues[i] == cur) ? Accent : TileBack;
			}
		}

		protected override void OnDeactivate(EventArgs e)
		{
			base.OnDeactivate(e);
			if (!closing)
			{
				closing = true;
				BeginInvoke((Action)delegate
				{
					Close();
				});
			}
		}
	}
	internal static class GL
	{
		public delegate uint dCreateShader(uint type);

		public delegate void dShaderSource(uint shader, int count, string[] src, int[] len);

		public delegate void dCompileShader(uint shader);

		public delegate void dGetShaderiv(uint shader, uint pname, out int value);

		public delegate void dGetShaderInfoLog(uint shader, int max, out int len, StringBuilder log);

		public delegate uint dCreateProgram();

		public delegate void dAttachShader(uint prog, uint shader);

		public delegate void dLinkProgram(uint prog);

		public delegate void dGetProgramiv(uint prog, uint pname, out int value);

		public delegate void dGetProgramInfoLog(uint prog, int max, out int len, StringBuilder log);

		public delegate void dUseProgram(uint prog);

		public delegate void dDeleteShader(uint shader);

		public delegate void dDeleteProgram(uint prog);

		public delegate int dGetUniformLocation(uint prog, string name);

		public delegate void dUniform1f(int loc, float v);

		public delegate void dUniform3f(int loc, float x, float y, float z);

		public delegate void dUniform4f(int loc, float x, float y, float z, float w);

		public delegate void dUniform1i(int loc, int v);

		public delegate void dGenObjects(int n, uint[] ids);

		public delegate void dBindVertexArray(uint vao);

		public delegate void dBindFramebuffer(uint target, uint fbo);

		public delegate void dFramebufferTexture2D(uint target, uint attachment, uint texTarget, uint tex, int level);

		public delegate uint dCheckFramebufferStatus(uint target);

		public delegate void dBlitFramebuffer(int sx0, int sy0, int sx1, int sy1, int dx0, int dy0, int dx1, int dy1, uint mask, uint filter);

		public delegate void dActiveTexture(uint unit);

		public delegate bool dSwapInterval(int interval);

		public delegate void dGenerateMipmap(uint target);

		private const string L = "opengl32.dll";

		public const uint FRAGMENT_SHADER = 35632u;

		public const uint VERTEX_SHADER = 35633u;

		public const uint COMPILE_STATUS = 35713u;

		public const uint LINK_STATUS = 35714u;

		public const uint INFO_LOG_LENGTH = 35716u;

		public const uint TRIANGLES = 4u;

		public const uint COLOR_BUFFER_BIT = 16384u;

		public const uint TEXTURE_2D = 3553u;

		public const uint TEXTURE0 = 33984u;

		public const uint RGBA = 6408u;

		public const uint BGRA = 32993u;

		public const uint UNSIGNED_BYTE = 5121u;

		public const int RGBA8 = 32856;

		public const uint TEXTURE_MAG_FILTER = 10240u;

		public const uint TEXTURE_MIN_FILTER = 10241u;

		public const uint TEXTURE_WRAP_S = 10242u;

		public const uint TEXTURE_WRAP_T = 10243u;

		public const int LINEAR_MIPMAP_LINEAR = 9987;

		public const int NEAREST = 9728;

		public const int LINEAR = 9729;

		public const int REPEAT = 10497;

		public const int CLAMP_TO_EDGE = 33071;

		public const uint FRAMEBUFFER = 36160u;

		public const uint READ_FRAMEBUFFER = 36008u;

		public const uint DRAW_FRAMEBUFFER = 36009u;

		public const uint COLOR_ATTACHMENT0 = 36064u;

		public const uint FRAMEBUFFER_COMPLETE = 36053u;

		public const uint RENDERER = 7937u;

		public const uint VERSION = 7938u;

		public const uint PACK_ALIGNMENT = 3333u;

		public static dCreateShader CreateShader;

		public static dShaderSource ShaderSource;

		public static dCompileShader CompileShader;

		public static dGetShaderiv GetShaderiv;

		public static dGetShaderInfoLog GetShaderInfoLog;

		public static dCreateProgram CreateProgram;

		public static dAttachShader AttachShader;

		public static dLinkProgram LinkProgram;

		public static dGetProgramiv GetProgramiv;

		public static dGetProgramInfoLog GetProgramInfoLog;

		public static dUseProgram UseProgram;

		public static dDeleteShader DeleteShader;

		public static dDeleteProgram DeleteProgram;

		public static dGetUniformLocation GetUniformLocation;

		public static dUniform1f Uniform1f;

		public static dUniform3f Uniform3f;

		public static dUniform4f Uniform4f;

		public static dUniform1i Uniform1i;

		public static dGenObjects GenVertexArrays;

		public static dBindVertexArray BindVertexArray;

		public static dGenObjects GenFramebuffers;

		public static dGenObjects DeleteFramebuffers;

		public static dBindFramebuffer BindFramebuffer;

		public static dFramebufferTexture2D FramebufferTexture2D;

		public static dCheckFramebufferStatus CheckFramebufferStatus;

		public static dBlitFramebuffer BlitFramebuffer;

		public static dActiveTexture ActiveTexture;

		public static dSwapInterval SwapInterval;

		public static dGenerateMipmap GenerateMipmap;

		[DllImport("opengl32.dll")]
		public static extern IntPtr wglCreateContext(IntPtr dc);

		[DllImport("opengl32.dll")]
		public static extern bool wglMakeCurrent(IntPtr dc, IntPtr rc);

		[DllImport("opengl32.dll")]
		public static extern bool wglDeleteContext(IntPtr rc);

		[DllImport("opengl32.dll", CharSet = CharSet.Ansi)]
		public static extern IntPtr wglGetProcAddress(string name);

		[DllImport("opengl32.dll")]
		public static extern void glViewport(int x, int y, int w, int h);

		[DllImport("opengl32.dll")]
		public static extern void glClearColor(float r, float g, float b, float a);

		[DllImport("opengl32.dll")]
		public static extern void glClear(uint mask);

		[DllImport("opengl32.dll")]
		public static extern void glDrawArrays(uint mode, int first, int count);

		[DllImport("opengl32.dll")]
		public static extern void glGenTextures(int n, uint[] tex);

		[DllImport("opengl32.dll")]
		public static extern void glDeleteTextures(int n, uint[] tex);

		[DllImport("opengl32.dll")]
		public static extern void glBindTexture(uint target, uint tex);

		[DllImport("opengl32.dll")]
		public static extern void glTexImage2D(uint target, int level, int internalFormat, int w, int h, int border, uint format, uint type, IntPtr data);

		[DllImport("opengl32.dll")]
		public static extern void glTexImage2D(uint target, int level, int internalFormat, int w, int h, int border, uint format, uint type, byte[] data);

		[DllImport("opengl32.dll")]
		public static extern void glTexParameteri(uint target, uint pname, int param);

		[DllImport("opengl32.dll")]
		public static extern void glReadPixels(int x, int y, int w, int h, uint format, uint type, IntPtr data);

		[DllImport("opengl32.dll")]
		public static extern void glPixelStorei(uint pname, int param);

		[DllImport("opengl32.dll")]
		public static extern IntPtr glGetString(uint name);

		[DllImport("opengl32.dll")]
		public static extern void glFinish();

		private static T P<T>(string name) where T : class
		{
			IntPtr ptr = wglGetProcAddress(name);
			long num = ptr.ToInt64();
			if (num == 0 || num == 1 || num == 2 || num == 3 || num == -1)
			{
				return null;
			}
			return (T)(object)Marshal.GetDelegateForFunctionPointer(ptr, typeof(T));
		}

		private static T Req<T>(string name) where T : class
		{
			T val = P<T>(name);
			if (val == null)
			{
				throw new Exception("OpenGL 3.0 is required (missing " + name + ")");
			}
			return val;
		}

		public static void Load()
		{
			CreateShader = Req<dCreateShader>("glCreateShader");
			ShaderSource = Req<dShaderSource>("glShaderSource");
			CompileShader = Req<dCompileShader>("glCompileShader");
			GetShaderiv = Req<dGetShaderiv>("glGetShaderiv");
			GetShaderInfoLog = Req<dGetShaderInfoLog>("glGetShaderInfoLog");
			CreateProgram = Req<dCreateProgram>("glCreateProgram");
			AttachShader = Req<dAttachShader>("glAttachShader");
			LinkProgram = Req<dLinkProgram>("glLinkProgram");
			GetProgramiv = Req<dGetProgramiv>("glGetProgramiv");
			GetProgramInfoLog = Req<dGetProgramInfoLog>("glGetProgramInfoLog");
			UseProgram = Req<dUseProgram>("glUseProgram");
			DeleteShader = Req<dDeleteShader>("glDeleteShader");
			DeleteProgram = Req<dDeleteProgram>("glDeleteProgram");
			GetUniformLocation = Req<dGetUniformLocation>("glGetUniformLocation");
			Uniform1f = Req<dUniform1f>("glUniform1f");
			Uniform3f = Req<dUniform3f>("glUniform3f");
			Uniform4f = Req<dUniform4f>("glUniform4f");
			Uniform1i = Req<dUniform1i>("glUniform1i");
			GenVertexArrays = Req<dGenObjects>("glGenVertexArrays");
			BindVertexArray = Req<dBindVertexArray>("glBindVertexArray");
			GenFramebuffers = Req<dGenObjects>("glGenFramebuffers");
			DeleteFramebuffers = Req<dGenObjects>("glDeleteFramebuffers");
			BindFramebuffer = Req<dBindFramebuffer>("glBindFramebuffer");
			FramebufferTexture2D = Req<dFramebufferTexture2D>("glFramebufferTexture2D");
			CheckFramebufferStatus = Req<dCheckFramebufferStatus>("glCheckFramebufferStatus");
			BlitFramebuffer = Req<dBlitFramebuffer>("glBlitFramebuffer");
			ActiveTexture = Req<dActiveTexture>("glActiveTexture");
			SwapInterval = P<dSwapInterval>("wglSwapIntervalEXT");
			GenerateMipmap = P<dGenerateMipmap>("glGenerateMipmap");
		}

		public static string GetString(uint name)
		{
			IntPtr intPtr = glGetString(name);
			if (!(intPtr == IntPtr.Zero))
			{
				return Marshal.PtrToStringAnsi(intPtr);
			}
			return "?";
		}
	}
	internal enum WallKind
	{
		Shader,
		Gif,
		Video
	}
	internal class Wall
	{
		public string Id;

		public string Name;

		public string Collection;

		public string FilePath;

		public WallKind Kind;

		public int Fps;

		public bool Safe = true;
	}
	internal class Scene
	{
		public string Name;

		public string Common;

		public string[] Buffers = new string[4];

		public string Image;

		public string[][] Channels = new string[5][];

		public string ImagePath;

		public string GifPath;

		public bool Safe;
	}
	internal static class Library
	{
		public const string GifShader = "void mainImage(out vec4 O, in vec2 F) {\n    vec2 r = iResolution.xy, t = max(iChannelResolution[0].xy, vec2(1.0));\n    float s = max(r.x / t.x, r.y / t.y);\n    O = texture(iChannel0, (F - 0.5 * r) / (t * s) + 0.5);\n}\n";

		private static readonly string[] Media = new string[4] { ".mp4", ".wmv", ".mov", ".m4v" };

		private static readonly string[] BufNames = new string[4] { "bufa", "bufb", "bufc", "bufd" };

		public static List<Wall> Scan(string dir)
		{
			List<Wall> list = new List<Wall>();
			if (!Directory.Exists(dir))
			{
				return list;
			}
			string[] files = Directory.GetFiles(dir);
			foreach (string text in files)
			{
				string text2 = Path.GetExtension(text).ToLowerInvariant();
				string fileNameWithoutExtension = Path.GetFileNameWithoutExtension(text);
				Wall wall = new Wall();
				wall.FilePath = text;
				wall.Id = fileNameWithoutExtension;
				wall.Name = fileNameWithoutExtension;
				Wall wall2 = wall;
				if (text2 == ".glsl")
				{
					if (fileNameWithoutExtension.Contains("."))
					{
						continue;
					}
					wall2.Kind = WallKind.Shader;
					ReadHeader(wall2);
				}
				else if (text2 == ".gif")
				{
					wall2.Kind = WallKind.Gif;
					wall2.Collection = "My Media";
					wall2.Safe = false;
				}
				else
				{
					if (Array.IndexOf(Media, text2) < 0)
					{
						continue;
					}
					wall2.Kind = WallKind.Video;
					wall2.Collection = "My Media";
					wall2.Safe = false;
				}
				if (wall2.Collection == null)
				{
					int num = wall2.Name.IndexOf(" - ", StringComparison.Ordinal);
					wall2.Collection = ((num > 0) ? wall2.Name.Substring(0, num).Trim() : "Classic");
				}
				list.Add(wall2);
			}
			list.Sort((Wall a, Wall b) => string.Compare(a.Name, b.Name, StringComparison.OrdinalIgnoreCase));
			return list;
		}

		public static List<string> Collections(List<Wall> walls)
		{
			List<string> list = new List<string>();
			foreach (Wall wall in walls)
			{
				if (!list.Contains(wall.Collection))
				{
					list.Add(wall.Collection);
				}
			}
			list.Sort(StringComparer.OrdinalIgnoreCase);
			return list;
		}

		private static void ReadHeader(Wall w)
		{
			try
			{
				using (StreamReader streamReader = new StreamReader(w.FilePath))
				{
					for (int i = 0; i < 8; i++)
					{
						string text = streamReader.ReadLine();
						if (text != null)
						{
							text = text.Trim();
							string value;
							if (Tag(text, "name", out value))
							{
								w.Name = value;
							}
							else if (Tag(text, "collection", out value))
							{
								w.Collection = value;
							}
							else if (Tag(text, "fps", out value))
							{
								int.TryParse(value, out w.Fps);
							}
							else if (Tag(text, "safe", out value))
							{
								w.Safe = value.ToLowerInvariant() != "off";
							}
							continue;
						}
						break;
					}
				}
			}
			catch (IOException)
			{
			}
		}

		private static bool Tag(string line, string key, out string value)
		{
			value = null;
			string text = "// " + key + ":";
			if (!line.StartsWith(text, StringComparison.OrdinalIgnoreCase))
			{
				return false;
			}
			value = line.Substring(text.Length).Trim();
			return true;
		}

		public static string ImageFor(Wall w)
		{
			string text = Path.ChangeExtension(w.FilePath, ".png");
			if (!File.Exists(text))
			{
				return null;
			}
			return text;
		}

		public static bool Touches(Wall w, string changedPath)
		{
			string directoryName = Path.GetDirectoryName(w.FilePath);
			string fileName = Path.GetFileName(changedPath);
			if (string.Equals(Path.GetDirectoryName(changedPath), directoryName, StringComparison.OrdinalIgnoreCase))
			{
				return fileName.StartsWith(w.Id + ".", StringComparison.OrdinalIgnoreCase);
			}
			return true;
		}

		public static Scene Build(Wall w)
		{
			Scene scene = new Scene();
			scene.Name = w.Name;
			scene.Safe = w.Safe;
			Scene scene2 = scene;
			string directoryName = Path.GetDirectoryName(w.FilePath);
			if (w.Kind == WallKind.Gif)
			{
				scene2.Image = "void mainImage(out vec4 O, in vec2 F) {\n    vec2 r = iResolution.xy, t = max(iChannelResolution[0].xy, vec2(1.0));\n    float s = max(r.x / t.x, r.y / t.y);\n    O = texture(iChannel0, (F - 0.5 * r) / (t * s) + 0.5);\n}\n";
				scene2.GifPath = w.FilePath;
				scene2.Channels[4] = new string[4] { "image", "noise", "noise", "noise" };
				return scene2;
			}
			scene2.ImagePath = ImageFor(w);
			scene2.Image = Preprocess(File.ReadAllText(w.FilePath), directoryName, 0);
			scene2.Channels[4] = Bindings(scene2.Image, scene2.ImagePath != null);
			string path = Path.Combine(directoryName, w.Id + ".common.glsl");
			if (File.Exists(path))
			{
				scene2.Common = Preprocess(File.ReadAllText(path), directoryName, 0);
			}
			for (int i = 0; i < 4; i++)
			{
				string path2 = Path.Combine(directoryName, w.Id + "." + BufNames[i] + ".glsl");
				if (File.Exists(path2))
				{
					scene2.Buffers[i] = Preprocess(File.ReadAllText(path2), directoryName, 0);
					scene2.Channels[i] = Bindings(scene2.Buffers[i], scene2.ImagePath != null);
				}
			}
			return scene2;
		}

		public static Scene BuildFile(string path, string includeDir, string imagePath)
		{
			Scene scene = new Scene();
			scene.Name = Path.GetFileNameWithoutExtension(path);
			scene.ImagePath = imagePath;
			scene.Safe = false;
			Scene scene2 = scene;
			scene2.Image = Preprocess(File.ReadAllText(path), includeDir, 0);
			scene2.Channels[4] = Bindings(scene2.Image, imagePath != null);
			return scene2;
		}

		private static string[] Bindings(string src, bool hasImage)
		{
			string[] array = new string[4]
			{
				hasImage ? "image" : "noise",
				"noise",
				"noise",
				"noise"
			};
			foreach (Match item in Regex.Matches(src, "//\\s*iChannel([0-3])\\s*:\\s*(\\w+)", RegexOptions.IgnoreCase))
			{
				array[item.Groups[1].Value[0] - 48] = item.Groups[2].Value.ToLowerInvariant();
			}
			return array;
		}

		private static string Preprocess(string src, string dir, int depth)
		{
			if (depth > 4 || src.IndexOf("#include", StringComparison.Ordinal) < 0)
			{
				return src;
			}
			StringBuilder stringBuilder = new StringBuilder();
			string[] array = src.Replace("\r\n", "\n").Split('\n');
			for (int i = 0; i < array.Length; i++)
			{
				Match match = Regex.Match(array[i], "^\\s*#include\\s+\"([^\"]+)\"");
				if (!match.Success)
				{
					stringBuilder.Append(array[i]).Append('\n');
					continue;
				}
				string value = match.Groups[1].Value;
				string path = Path.Combine(dir, value);
				if (!File.Exists(path))
				{
					path = Path.Combine(Path.Combine(dir, "lib"), value);
				}
				if (!File.Exists(path))
				{
					throw new FileNotFoundException("#include not found: " + value);
				}
				stringBuilder.Append(Preprocess(File.ReadAllText(path), dir, depth + 1)).Append('\n');
				stringBuilder.Append("#line ").Append(i + 2).Append('\n');
			}
			return stringBuilder.ToString();
		}
	}
	internal static class Native
	{
		public struct RECT
		{
			public int Left;

			public int Top;

			public int Right;

			public int Bottom;
		}

		public struct POINT
		{
			public int X;

			public int Y;
		}

		public struct MONITORINFO
		{
			public int cbSize;

			public RECT rcMonitor;

			public RECT rcWork;

			public uint dwFlags;
		}

		public struct PIXELFORMATDESCRIPTOR
		{
			public ushort nSize;

			public ushort nVersion;

			public uint dwFlags;

			public byte iPixelType;

			public byte cColorBits;

			public byte cRedBits;

			public byte cRedShift;

			public byte cGreenBits;

			public byte cGreenShift;

			public byte cBlueBits;

			public byte cBlueShift;

			public byte cAlphaBits;

			public byte cAlphaShift;

			public byte cAccumBits;

			public byte cAccumRedBits;

			public byte cAccumGreenBits;

			public byte cAccumBlueBits;

			public byte cAccumAlphaBits;

			public byte cDepthBits;

			public byte cStencilBits;

			public byte cAuxBuffers;

			public byte iLayerType;

			public byte bReserved;

			public uint dwLayerMask;

			public uint dwVisibleMask;

			public uint dwDamageMask;
		}

		public delegate bool EnumWindowsProc(IntPtr hwnd, IntPtr lParam);

		public const uint GW_HWNDNEXT = 2u;

		public const uint SWP_NOSIZE = 1u;

		public const uint SWP_NOMOVE = 2u;

		public const uint SWP_NOZORDER = 4u;

		public const uint SWP_NOACTIVATE = 16u;

		public const uint SWP_SHOWWINDOW = 64u;

		public const uint ES_CONTINUOUS = 2147483648u;

		public const uint ES_SYSTEM_REQUIRED = 1u;

		public const uint ES_DISPLAY_REQUIRED = 2u;

		[DllImport("user32.dll", CharSet = CharSet.Unicode)]
		public static extern IntPtr FindWindow(string cls, string name);

		[DllImport("user32.dll", CharSet = CharSet.Unicode)]
		public static extern IntPtr FindWindowEx(IntPtr parent, IntPtr after, string cls, string name);

		[DllImport("user32.dll")]
		public static extern IntPtr SendMessageTimeout(IntPtr h, uint msg, IntPtr w, IntPtr l, uint flags, uint timeout, out IntPtr result);

		[DllImport("user32.dll")]
		public static extern bool EnumWindows(EnumWindowsProc cb, IntPtr lParam);

		[DllImport("user32.dll")]
		public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);

		[DllImport("user32.dll")]
		public static extern bool GetClientRect(IntPtr h, out RECT r);

		[DllImport("user32.dll")]
		public static extern bool GetWindowRect(IntPtr h, out RECT r);

		[DllImport("user32.dll")]
		public static extern IntPtr GetForegroundWindow();

		[DllImport("user32.dll")]
		public static extern bool IsZoomed(IntPtr h);

		[DllImport("user32.dll")]
		public static extern bool IsIconic(IntPtr h);

		[DllImport("user32.dll")]
		public static extern bool IsWindowVisible(IntPtr h);

		[DllImport("user32.dll")]
		public static extern bool IsWindow(IntPtr h);

		[DllImport("user32.dll", CharSet = CharSet.Unicode)]
		public static extern int GetClassName(IntPtr h, StringBuilder sb, int max);

		[DllImport("user32.dll")]
		public static extern IntPtr MonitorFromWindow(IntPtr h, uint flags);

		[DllImport("user32.dll")]
		public static extern bool GetMonitorInfo(IntPtr mon, ref MONITORINFO mi);

		[DllImport("user32.dll")]
		public static extern bool GetCursorPos(out POINT p);

		[DllImport("user32.dll")]
		public static extern IntPtr GetDC(IntPtr h);

		[DllImport("user32.dll")]
		public static extern int ReleaseDC(IntPtr h, IntPtr dc);

		[DllImport("user32.dll")]
		public static extern bool SetLayeredWindowAttributes(IntPtr h, uint key, byte alpha, uint flags);

		[DllImport("user32.dll", CharSet = CharSet.Unicode)]
		public static extern bool SystemParametersInfo(uint action, uint param, string pv, uint flags);

		[DllImport("user32.dll", CharSet = CharSet.Unicode)]
		public static extern uint RegisterWindowMessage(string s);

		[DllImport("user32.dll")]
		public static extern IntPtr RegisterPowerSettingNotification(IntPtr h, ref Guid g, int flags);

		[DllImport("user32.dll")]
		public static extern bool SetProcessDPIAware();

		[DllImport("user32.dll")]
		public static extern IntPtr GetWindow(IntPtr h, uint cmd);

		[DllImport("user32.dll")]
		public static extern IntPtr GetAncestor(IntPtr h, uint flags);

		[DllImport("user32.dll")]
		public static extern IntPtr WindowFromPoint(POINT p);

		[DllImport("user32.dll")]
		public static extern short GetAsyncKeyState(int vk);

		[DllImport("user32.dll")]
		public static extern IntPtr SendMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);

		[DllImport("user32.dll")]
		public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);

		[DllImport("user32.dll")]
		public static extern int GetWindowLong(IntPtr h, int index);

		[DllImport("user32.dll")]
		public static extern int SetWindowLong(IntPtr h, int index, int value);

		[DllImport("user32.dll", EntryPoint = "SystemParametersInfoW")]
		public static extern bool SystemParametersInfoInt(uint action, uint param, IntPtr pv, uint flags);

		[DllImport("user32.dll")]
		public static extern bool ShowWindow(IntPtr h, int cmd);

		[DllImport("kernel32.dll")]
		public static extern uint SetThreadExecutionState(uint flags);

		[DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
		public static extern IntPtr CreateWaitableTimerExW(IntPtr attr, string name, uint flags, uint access);

		[DllImport("kernel32.dll")]
		public static extern bool SetWaitableTimer(IntPtr timer, ref long due, int period, IntPtr cb, IntPtr arg, bool resume);

		[DllImport("kernel32.dll")]
		public static extern uint WaitForSingleObject(IntPtr h, uint ms);

		[DllImport("kernel32.dll")]
		public static extern bool CloseHandle(IntPtr h);

		[DllImport("gdi32.dll")]
		public static extern int ChoosePixelFormat(IntPtr dc, ref PIXELFORMATDESCRIPTOR pfd);

		[DllImport("gdi32.dll")]
		public static extern bool SetPixelFormat(IntPtr dc, int format, ref PIXELFORMATDESCRIPTOR pfd);

		[DllImport("gdi32.dll")]
		public static extern bool SwapBuffers(IntPtr dc);

		public static string ClassOf(IntPtr h)
		{
			StringBuilder stringBuilder = new StringBuilder(256);
			GetClassName(h, stringBuilder, stringBuilder.Capacity);
			return stringBuilder.ToString();
		}
	}
	internal static class Program
	{
		[STAThread]
		private static void Main(string[] args)
		{
			try
			{
				Native.SetProcessDPIAware();
			}
			catch (EntryPointNotFoundException)
			{
			}
			System.Windows.Forms.Application.EnableVisualStyles();
			System.Windows.Forms.Application.SetCompatibleTextRenderingDefault(false);
			string baseDirectory = AppDomain.CurrentDomain.BaseDirectory;
			bool flag = System.Windows.Forms.Application.ExecutablePath.EndsWith(".scr", StringComparison.OrdinalIgnoreCase);
			string text = ((args.Length > 0) ? args[0].ToLowerInvariant() : "");
			if (text.StartsWith("/s") || text.StartsWith("/p") || text.StartsWith("/c") || (flag && text == ""))
			{
				Log.Init(baseDirectory, "Driftwall-saver.log");
				System.Windows.Forms.Application.ThreadException += delegate(object obj2, ThreadExceptionEventArgs e)
				{
					Log.Write("saver error: " + e.Exception);
				};
				if (text.StartsWith("/s"))
				{
					Saver.Run(baseDirectory);
				}
				else if (text.StartsWith("/p"))
				{
					string s = ((text.Length > 3) ? text.Substring(3) : ((args.Length > 1) ? args[1] : "0"));
					long result;
					if (long.TryParse(s, out result) && result != 0)
					{
						Saver.Preview(baseDirectory, new IntPtr(result));
					}
				}
				else
				{
					SaverSettings.ShowDialog(baseDirectory);
				}
				return;
			}
			Log.Init(baseDirectory, "Driftwall.log");
			AppDomain.CurrentDomain.UnhandledException += delegate(object obj2, UnhandledExceptionEventArgs e)
			{
				Log.Write("crash: " + e.ExceptionObject);
			};
			System.Windows.Forms.Application.ThreadException += delegate(object obj2, ThreadExceptionEventArgs e)
			{
				Log.Write("error: " + e.Exception);
			};
			if (text == "--snap")
			{
				Snap(baseDirectory, args);
				return;
			}
			if (text == "--snap-splash")
			{
				SnapSplash(baseDirectory, args);
				return;
			}
			bool createdNew;
			using (Mutex obj = new Mutex(true, "Local\\Driftwall.SingleInstance", out createdNew))
			{
				if (!createdNew)
				{
					IntPtr intPtr = Native.FindWindow(null, "Driftwall.MessageWindow");
					if (intPtr != IntPtr.Zero)
					{
						Native.PostMessage(intPtr, 32836u, IntPtr.Zero, IntPtr.Zero);
					}
					return;
				}
				Log.Write("started");
				if (new Settings(Path.Combine(baseDirectory, "settings.ini")).GetBool("splash", true))
				{
					SplashForm.Launch(baseDirectory);
				}
				App app = new App(baseDirectory);
				if (text == "--gallery")
				{
					app.ShowGallery();
				}
				System.Windows.Forms.Application.Run(app);
				GC.KeepAlive(obj);
			}
		}

		private static void SnapSplash(string appDir, string[] args)
		{
			string text = args[1];
			float time = ((args.Length > 2) ? float.Parse(args[2], CultureInfo.InvariantCulture) : 2f);
			string text2 = Path.ChangeExtension(text, ".title.png");
			SplashForm.DrawTitle(text2);
			NativeWindow nativeWindow = new NativeWindow();
			nativeWindow.CreateHandle(new CreateParams
			{
				ClassStyle = 32,
				Style = int.MinValue,
				Width = 800,
				Height = 450
			});
			using (Renderer renderer = new Renderer())
			{
				renderer.Init(nativeWindow.Handle);
				string text3 = renderer.Load(Library.BuildFile(Path.Combine(appDir, "splash.glsl"), Path.Combine(appDir, "wallpapers"), text2));
				if (text3 != null)
				{
					File.WriteAllText(text + ".err.txt", text3);
					return;
				}
				using (Bitmap bitmap = renderer.Snapshot(1000, 562, time))
				{
					bitmap.Save(text, ImageFormat.Png);
				}
			}
			nativeWindow.DestroyHandle();
		}

		private static void Snap(string appDir, string[] args)
		{
			string text = ((args.Length > 1) ? args[1] : Path.Combine(appDir, "previews"));
			int num = ((args.Length > 2) ? int.Parse(args[2]) : 480);
			int num2 = ((args.Length > 3) ? int.Parse(args[3]) : 270);
			float time = ((args.Length > 4) ? float.Parse(args[4], CultureInfo.InvariantCulture) : 6f);
			string text2 = ((args.Length > 5) ? args[5] : null);
			Directory.CreateDirectory(text);
			NativeWindow nativeWindow = new NativeWindow();
			CreateParams createParams = new CreateParams();
			createParams.ClassStyle = 32;
			createParams.Style = int.MinValue;
			createParams.Width = num;
			createParams.Height = num2;
			nativeWindow.CreateHandle(createParams);
			StringBuilder stringBuilder = new StringBuilder();
			using (Renderer renderer = new Renderer())
			{
				renderer.Init(nativeWindow.Handle);
				stringBuilder.AppendLine("GL: " + renderer.GLInfo);
				foreach (Wall item in Library.Scan(Path.Combine(appDir, "wallpapers")))
				{
					if (text2 != null && item.Id != text2)
					{
						continue;
					}
					if (item.Kind == WallKind.Video)
					{
						stringBuilder.AppendLine("SKIP " + item.Id + " (video)");
						continue;
					}
					string text3;
					try
					{
						text3 = renderer.Load(Library.Build(item));
					}
					catch (Exception ex)
					{
						text3 = ex.Message;
					}
					if (text3 != null)
					{
						stringBuilder.AppendLine("FAIL " + item.Id + ": " + text3);
						continue;
					}
					using (Bitmap bitmap = renderer.Snapshot(num, num2, time))
					{
						bitmap.Save(Path.Combine(text, item.Id + ".png"), ImageFormat.Png);
					}
					double num3 = renderer.Bench(1440, 810, 20);
					stringBuilder.AppendLine(string.Format(CultureInfo.InvariantCulture, "OK   {0,-22} {1,6:0.00} ms/frame  [{2}] {3}", item.Id, num3, item.Collection, item.Name));
				}
			}
			File.WriteAllText(Path.Combine(text, "report.txt"), stringBuilder.ToString());
			nativeWindow.DestroyHandle();
		}
	}
	internal class Renderer : IDisposable
	{
		private class Pass
		{
			public uint Prog;

			public int uRes;

			public int uTime;

			public int uDelta;

			public int uRate;

			public int uFrame;

			public int uMouse;

			public int uDate;

			public int uSafe;

			public int uSeed;

			public readonly int[] uCh = new int[4];

			public readonly int[] uChRes = new int[4];

			public string[] Bind;

			public readonly uint[] Fbo = new uint[2];

			public readonly uint[] Tex = new uint[2];

			public int Cur;
		}

		private const string VS = "#version 330 core\nvoid main(){ vec2 p = vec2(gl_VertexID == 1 ? 3.0 : -1.0, gl_VertexID == 2 ? 3.0 : -1.0); gl_Position = vec4(p, 0.0, 1.0); }\n";

		private const string Header = "#version 330 core\nuniform vec3 iResolution;\nuniform float iTime;\nuniform float iTimeDelta;\nuniform float iFrameRate;\nuniform int iFrame;\nuniform vec4 iMouse;\nuniform vec4 iDate;\nuniform float iSampleRate;\nuniform float iChannelTime[4];\nuniform vec3 iChannelResolution[4];\nuniform sampler2D iChannel0;\nuniform sampler2D iChannel1;\nuniform sampler2D iChannel2;\nuniform sampler2D iChannel3;\nuniform vec4 dw_Safe;\nuniform float dw_Seed;\nout vec4 dw_FragColor;\n";

		private const string ImageFooter = "\nvoid main(){ vec4 c = vec4(0.0, 0.0, 0.0, 1.0); mainImage(c, (gl_FragCoord.xy - dw_Safe.xy) / dw_Safe.z); dw_FragColor = vec4(c.rgb, 1.0); }\n";

		private const string BufferFooter = "\nvoid main(){ vec4 c = vec4(0.0); mainImage(c, gl_FragCoord.xy); dw_FragColor = c; }\n";

		private IntPtr hwnd;

		private IntPtr dc;

		private IntPtr rc;

		private uint vao;

		private uint fbo;

		private uint fboTex;

		private uint noiseTex;

		private uint imageTex;

		public float Seed;

		private int fboW;

		private int fboH;

		private int imageW;

		private int imageH;

		private int bufW;

		private int bufH;

		private readonly Pass[] buffers = new Pass[4];

		private Pass image;

		private readonly List<uint> gifTex = new List<uint>();

		private readonly List<float> gifEnd = new List<float>();

		private int gifW;

		private int gifH;

		public string GLInfo;

		public void Init(IntPtr window)
		{
			hwnd = window;
			dc = Native.GetDC(hwnd);
			Native.PIXELFORMATDESCRIPTOR pfd = new Native.PIXELFORMATDESCRIPTOR
			{
				nSize = (ushort)Marshal.SizeOf(typeof(Native.PIXELFORMATDESCRIPTOR)),
				nVersion = 1,
				dwFlags = 37u,
				cColorBits = 32
			};
			int num = Native.ChoosePixelFormat(dc, ref pfd);
			if (num == 0 || !Native.SetPixelFormat(dc, num, ref pfd))
			{
				throw new Exception("Could not set a pixel format");
			}
			rc = GL.wglCreateContext(dc);
			if (rc == IntPtr.Zero || !GL.wglMakeCurrent(dc, rc))
			{
				throw new Exception("Could not create an OpenGL context");
			}
			GL.Load();
			GLInfo = GL.GetString(7937u) + " / " + GL.GetString(7938u);
			if (GL.SwapInterval != null)
			{
				GL.SwapInterval(0);
			}
			uint[] array = new uint[1];
			GL.GenVertexArrays(1, array);
			vao = array[0];
			GL.BindVertexArray(vao);
			GL.GenFramebuffers(1, array);
			fbo = array[0];
			Random random = new Random(1337);
			byte[] array2 = new byte[262144];
			random.NextBytes(array2);
			noiseTex = NewTexture(256, 256, 32856, 6408u, 5121u, array2, true);
		}

		private static uint NewTexture(int w, int h, int internalFormat, uint format, uint type, byte[] data, bool repeat)
		{
			uint[] array = new uint[1];
			GL.glGenTextures(1, array);
			GL.glBindTexture(3553u, array[0]);
			if (data != null)
			{
				GL.glTexImage2D(3553u, 0, internalFormat, w, h, 0, format, type, data);
			}
			else
			{
				GL.glTexImage2D(3553u, 0, internalFormat, w, h, 0, format, type, IntPtr.Zero);
			}
			GL.glTexParameteri(3553u, 10241u, 9729);
			GL.glTexParameteri(3553u, 10240u, 9729);
			GL.glTexParameteri(3553u, 10242u, repeat ? 10497 : 33071);
			GL.glTexParameteri(3553u, 10243u, repeat ? 10497 : 33071);
			return array[0];
		}

		private static void DeleteTexture(ref uint tex)
		{
			if (tex != 0)
			{
				GL.glDeleteTextures(1, new uint[1] { tex });
				tex = 0u;
			}
		}

		private static uint Upload(Bitmap src, int w, int h, bool mips)
		{
			using (Bitmap bitmap = new Bitmap(w, h, System.Drawing.Imaging.PixelFormat.Format32bppArgb))
			{
				using (Graphics graphics = Graphics.FromImage(bitmap))
				{
					graphics.InterpolationMode = InterpolationMode.HighQualityBicubic;
					graphics.DrawImage(src, 0, 0, w, h);
				}
				bitmap.RotateFlip(RotateFlipType.Rotate180FlipX);
				BitmapData bitmapData = bitmap.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadOnly, System.Drawing.Imaging.PixelFormat.Format32bppArgb);
				uint[] array = new uint[1];
				GL.glGenTextures(1, array);
				GL.glBindTexture(3553u, array[0]);
				GL.glPixelStorei(3317u, 4);
				GL.glTexImage2D(3553u, 0, 32856, w, h, 0, 32993u, 5121u, bitmapData.Scan0);
				bitmap.UnlockBits(bitmapData);
				bool flag = mips && GL.GenerateMipmap != null;
				if (flag)
				{
					GL.GenerateMipmap(3553u);
				}
				GL.glTexParameteri(3553u, 10241u, flag ? 9987 : 9729);
				GL.glTexParameteri(3553u, 10240u, 9729);
				GL.glTexParameteri(3553u, 10242u, 33071);
				GL.glTexParameteri(3553u, 10243u, 33071);
				return array[0];
			}
		}

		private void LoadGif(string path)
		{
			using (System.Drawing.Image image = System.Drawing.Image.FromFile(path))
			{
				FrameDimension dimension = new FrameDimension(image.FrameDimensionsList[0]);
				int num = Math.Min(image.GetFrameCount(dimension), 600);
				int[] array = new int[num];
				try
				{
					byte[] value = image.GetPropertyItem(20736).Value;
					for (int i = 0; i < num && i * 4 + 3 < value.Length; i++)
					{
						array[i] = BitConverter.ToInt32(value, i * 4);
					}
				}
				catch (ArgumentException)
				{
				}
				double num2 = Math.Min(1.0, Math.Min(1920.0 / (double)image.Width, Math.Sqrt(201326592.0 / (4.0 * (double)image.Width * (double)image.Height * (double)num))));
				gifW = Math.Max(1, (int)((double)image.Width * num2));
				gifH = Math.Max(1, (int)((double)image.Height * num2));
				float num3 = 0f;
				for (int j = 0; j < num; j++)
				{
					image.SelectActiveFrame(dimension, j);
					using (Bitmap src = new Bitmap(image))
					{
						gifTex.Add(Upload(src, gifW, gifH, false));
					}
					num3 += (float)((array[j] <= 1) ? 10 : array[j]) / 100f;
					gifEnd.Add(num3);
				}
			}
		}

		private uint Stage(uint type, string src, out string err)
		{
			err = null;
			uint num = GL.CreateShader(type);
			GL.ShaderSource(num, 1, new string[1] { src }, null);
			GL.CompileShader(num);
			int value;
			GL.GetShaderiv(num, 35713u, out value);
			if (value == 0)
			{
				err = InfoLog(num, true);
				GL.DeleteShader(num);
				return 0u;
			}
			return num;
		}

		private static string InfoLog(uint id, bool shader)
		{
			int value;
			if (shader)
			{
				GL.GetShaderiv(id, 35716u, out value);
			}
			else
			{
				GL.GetProgramiv(id, 35716u, out value);
			}
			StringBuilder stringBuilder = new StringBuilder(Math.Max(value, 1) + 1);
			int len;
			if (shader)
			{
				GL.GetShaderInfoLog(id, stringBuilder.Capacity, out len, stringBuilder);
			}
			else
			{
				GL.GetProgramInfoLog(id, stringBuilder.Capacity, out len, stringBuilder);
			}
			return stringBuilder.ToString().Trim();
		}

		private Pass Compile(string common, string src, string footer, string[] bind, string label, out string err)
		{
			uint num = Stage(35633u, "#version 330 core\nvoid main(){ vec2 p = vec2(gl_VertexID == 1 ? 3.0 : -1.0, gl_VertexID == 2 ? 3.0 : -1.0); gl_Position = vec4(p, 0.0, 1.0); }\n", out err);
			if (num == 0)
			{
				err = "vertex shader: " + err;
				return null;
			}
			string src2 = "#version 330 core\nuniform vec3 iResolution;\nuniform float iTime;\nuniform float iTimeDelta;\nuniform float iFrameRate;\nuniform int iFrame;\nuniform vec4 iMouse;\nuniform vec4 iDate;\nuniform float iSampleRate;\nuniform float iChannelTime[4];\nuniform vec3 iChannelResolution[4];\nuniform sampler2D iChannel0;\nuniform sampler2D iChannel1;\nuniform sampler2D iChannel2;\nuniform sampler2D iChannel3;\nuniform vec4 dw_Safe;\nuniform float dw_Seed;\nout vec4 dw_FragColor;\n" + ((common != null) ? ("#line 1\n" + common + "\n") : "") + "#line 1\n" + src + footer;
			uint num2 = Stage(35632u, src2, out err);
			if (num2 == 0)
			{
				GL.DeleteShader(num);
				err = label + ": " + err;
				return null;
			}
			uint num3 = GL.CreateProgram();
			GL.AttachShader(num3, num);
			GL.AttachShader(num3, num2);
			GL.LinkProgram(num3);
			GL.DeleteShader(num);
			GL.DeleteShader(num2);
			int value;
			GL.GetProgramiv(num3, 35714u, out value);
			if (value == 0)
			{
				err = label + " link: " + InfoLog(num3, false);
				GL.DeleteProgram(num3);
				return null;
			}
			Pass pass = new Pass();
			pass.Prog = num3;
			pass.Bind = bind ?? new string[4] { "noise", "noise", "noise", "noise" };
			Pass pass2 = pass;
			pass2.uRes = GL.GetUniformLocation(num3, "iResolution");
			pass2.uTime = GL.GetUniformLocation(num3, "iTime");
			pass2.uDelta = GL.GetUniformLocation(num3, "iTimeDelta");
			pass2.uRate = GL.GetUniformLocation(num3, "iFrameRate");
			pass2.uFrame = GL.GetUniformLocation(num3, "iFrame");
			pass2.uMouse = GL.GetUniformLocation(num3, "iMouse");
			pass2.uDate = GL.GetUniformLocation(num3, "iDate");
			pass2.uSafe = GL.GetUniformLocation(num3, "dw_Safe");
			pass2.uSeed = GL.GetUniformLocation(num3, "dw_Seed");
			for (int i = 0; i < 4; i++)
			{
				pass2.uCh[i] = GL.GetUniformLocation(num3, "iChannel" + i);
				pass2.uChRes[i] = GL.GetUniformLocation(num3, "iChannelResolution[" + i + "]");
			}
			return pass2;
		}

		private void Unload()
		{
			for (int i = 0; i < 4; i++)
			{
				FreePass(buffers[i]);
				buffers[i] = null;
			}
			FreePass(image);
			image = null;
			DeleteTexture(ref imageTex);
			for (int j = 0; j < gifTex.Count; j++)
			{
				uint tex = gifTex[j];
				DeleteTexture(ref tex);
			}
			gifTex.Clear();
			gifEnd.Clear();
			bufW = (bufH = 0);
		}

		private void FreePass(Pass p)
		{
			if (p == null)
			{
				return;
			}
			GL.DeleteProgram(p.Prog);
			for (int i = 0; i < 2; i++)
			{
				DeleteTexture(ref p.Tex[i]);
				if (p.Fbo[i] != 0)
				{
					GL.DeleteFramebuffers(1, new uint[1] { p.Fbo[i] });
					p.Fbo[i] = 0u;
				}
			}
		}

		public string Load(Scene s)
		{
			Unload();
			try
			{
				if (s.ImagePath != null)
				{
					using (Bitmap bitmap = new Bitmap(s.ImagePath))
					{
						imageW = bitmap.Width;
						imageH = bitmap.Height;
						imageTex = Upload(bitmap, bitmap.Width, bitmap.Height, true);
					}
				}
				if (s.GifPath != null)
				{
					LoadGif(s.GifPath);
				}
			}
			catch (Exception ex)
			{
				return "image: " + ex.Message;
			}
			string[] array = new string[4] { "Buffer A", "Buffer B", "Buffer C", "Buffer D" };
			string err;
			for (int i = 0; i < 4; i++)
			{
				if (s.Buffers[i] != null)
				{
					buffers[i] = Compile(s.Common, s.Buffers[i], "\nvoid main(){ vec4 c = vec4(0.0); mainImage(c, gl_FragCoord.xy); dw_FragColor = c; }\n", s.Channels[i], array[i], out err);
					if (buffers[i] == null)
					{
						Unload();
						return err;
					}
				}
			}
			image = Compile(s.Common, s.Image, "\nvoid main(){ vec4 c = vec4(0.0, 0.0, 0.0, 1.0); mainImage(c, (gl_FragCoord.xy - dw_Safe.xy) / dw_Safe.z); dw_FragColor = vec4(c.rgb, 1.0); }\n", s.Channels[4], "Image", out err);
			if (image == null)
			{
				Unload();
				return err;
			}
			return null;
		}

		private void EnsureTarget(int w, int h)
		{
			if (w != fboW || h != fboH || fboTex == 0)
			{
				DeleteTexture(ref fboTex);
				fboTex = NewTexture(w, h, 32856, 6408u, 5121u, null, false);
				GL.BindFramebuffer(36160u, fbo);
				GL.FramebufferTexture2D(36160u, 36064u, 3553u, fboTex, 0);
				if (GL.CheckFramebufferStatus(36160u) != 36053)
				{
					throw new Exception("Framebuffer incomplete");
				}
				fboW = w;
				fboH = h;
			}
		}

		private void EnsureBuffers(int w, int h)
		{
			if (w == bufW && h == bufH)
			{
				return;
			}
			Pass[] array = buffers;
			foreach (Pass pass in array)
			{
				if (pass == null)
				{
					continue;
				}
				for (int j = 0; j < 2; j++)
				{
					DeleteTexture(ref pass.Tex[j]);
					pass.Tex[j] = NewTexture(w, h, 34842, 6408u, 5126u, null, false);
					if (pass.Fbo[j] == 0)
					{
						uint[] array2 = new uint[1];
						GL.GenFramebuffers(1, array2);
						pass.Fbo[j] = array2[0];
					}
					GL.BindFramebuffer(36160u, pass.Fbo[j]);
					GL.FramebufferTexture2D(36160u, 36064u, 3553u, pass.Tex[j], 0);
					GL.glClearColor(0f, 0f, 0f, 0f);
					GL.glClear(16384u);
				}
			}
			bufW = w;
			bufH = h;
		}

		private void Channel(Pass pass, int i, Pass self, float time, out uint tex, out int w, out int h)
		{
			string text = pass.Bind[i];
			tex = noiseTex;
			w = 256;
			h = 256;
			if (text != null && text.Length == 4 && text.StartsWith("buf"))
			{
				int num = text[3] - 97;
				if (num >= 0 && num < 4 && buffers[num] != null && buffers[num].Tex[0] != 0)
				{
					Pass pass2 = buffers[num];
					tex = pass2.Tex[pass2.Cur];
					w = bufW;
					h = bufH;
				}
			}
			else
			{
				if (!(text == "image"))
				{
					return;
				}
				if (gifTex.Count > 0)
				{
					float num2 = gifEnd[gifEnd.Count - 1];
					float num3 = time % num2;
					int j;
					for (j = 0; j < gifEnd.Count - 1 && gifEnd[j] < num3; j++)
					{
					}
					tex = gifTex[j];
					w = gifW;
					h = gifH;
				}
				else if (imageTex != 0)
				{
					tex = imageTex;
					w = imageW;
					h = imageH;
				}
			}
		}

		private void Draw(Pass pass, int w, int h, float time, float dt, float fps, int frame, float[] mouse, float[] safe)
		{
			Draw(pass, w, h, w, h, time, dt, fps, frame, mouse, safe);
		}

		private void Draw(Pass pass, int w, int h, float resW, float resH, float time, float dt, float fps, int frame, float[] mouse, float[] safe)
		{
			GL.UseProgram(pass.Prog);
			GL.Uniform3f(pass.uRes, resW, resH, 1f);
			GL.Uniform1f(pass.uTime, time);
			GL.Uniform1f(pass.uDelta, dt);
			GL.Uniform1f(pass.uRate, fps);
			GL.Uniform1i(pass.uFrame, frame);
			GL.Uniform4f(pass.uMouse, mouse[0], mouse[1], mouse[2], mouse[3]);
			DateTime now = DateTime.Now;
			GL.Uniform4f(pass.uDate, now.Year, now.Month - 1, now.Day, (float)now.TimeOfDay.TotalSeconds);
			GL.Uniform4f(pass.uSafe, safe[0], safe[1], safe[2], 0f);
			if (pass.uSeed >= 0)
			{
				GL.Uniform1f(pass.uSeed, Seed);
			}
			for (int i = 0; i < 4; i++)
			{
				uint tex;
				int w2;
				int h2;
				Channel(pass, i, pass, time, out tex, out w2, out h2);
				GL.ActiveTexture((uint)(33984 + i));
				GL.glBindTexture(3553u, tex);
				GL.Uniform1i(pass.uCh[i], i);
				GL.Uniform3f(pass.uChRes[i], w2, h2, 1f);
			}
			GL.ActiveTexture(33984u);
			GL.glDrawArrays(4u, 0, 3);
		}

		public void Render(int w, int h, float scale, float time, float dt, float fps, int frame, float[] mouse, float[] safeRect, bool present)
		{
			Render(w, h, scale, time, dt, fps, frame, mouse, safeRect, present, null);
		}

		public void Render(int w, int h, float scale, float time, float dt, float fps, int frame, float[] mouse, float[] safeRect, bool present, float[] span)
		{
			int num = Math.Max(1, (int)((float)w * scale));
			int num2 = Math.Max(1, (int)((float)h * scale));
			bool flag = buffers[0] != null || buffers[1] != null || buffers[2] != null || buffers[3] != null;
			float[] array = new float[3] { 0f, 0f, 1f };
			float resW = num;
			float resH = num2;
			if (span != null && !flag && span[2] > 0f && span[3] > 0f)
			{
				// The image pass sees the whole desktop as iResolution and this monitor's
				// pixels shifted to where it sits in it. Multipass scenes keep per-monitor
				// buffers, so they are drawn per monitor.
				float sx = (float)num / (float)w;
				float sy = (float)num2 / (float)h;
				array[0] = (0f - span[0]) * sx;
				array[1] = (0f - span[1]) * sy;
				resW = span[2] * sx;
				resH = span[3] * sy;
			}
			else if (safeRect != null && !flag && safeRect[2] > 0f && safeRect[3] > 0f)
			{
				float num3 = safeRect[0] * scale;
				float num4 = safeRect[1] * scale;
				float num5 = safeRect[2] * scale;
				float num6 = safeRect[3] * scale;
				float num7 = Math.Min(num5 / (float)num, num6 / (float)num2);
				array[0] = num3 + (num5 - num7 * (float)num) * 0.5f;
				array[1] = num4 + (num6 - num7 * (float)num2) * 0.5f;
				array[2] = num7;
			}
			float[] array2 = new float[4];
			for (int i = 0; i < 4; i++)
			{
				float num8 = mouse[i] * scale;
				float num9 = Math.Abs(num8);
				float num10 = (num9 - array[i % 2]) / array[2];
				array2[i] = ((num8 == 0f) ? 0f : ((num8 < 0f) ? (0f - num10) : num10));
			}
			if (flag)
			{
				EnsureBuffers(num, num2);
				float[] safe = new float[3] { 0f, 0f, 1f };
				for (int j = 0; j < 4; j++)
				{
					Pass pass = buffers[j];
					if (pass != null)
					{
						int num11 = 1 - pass.Cur;
						GL.BindFramebuffer(36160u, pass.Fbo[num11]);
						GL.glViewport(0, 0, num, num2);
						Draw(pass, num, num2, time, dt, fps, frame, array2, safe);
						pass.Cur = num11;
					}
				}
			}
			EnsureTarget(num, num2);
			GL.BindFramebuffer(36160u, fbo);
			GL.glViewport(0, 0, num, num2);
			if (image == null)
			{
				GL.glClearColor(0f, 0f, 0f, 1f);
				GL.glClear(16384u);
			}
			else
			{
				Draw(image, num, num2, resW, resH, time, dt, fps, frame, array2, array);
			}
			if (present)
			{
				GL.BindFramebuffer(36008u, fbo);
				GL.BindFramebuffer(36009u, 0u);
				GL.glViewport(0, 0, w, h);
				GL.BlitFramebuffer(0, 0, num, num2, 0, 0, w, h, 16384u, (num == w && num2 == h) ? 9728u : 9729u);
				Native.SwapBuffers(dc);
			}
		}

		public Bitmap Snapshot(int w, int h, float time)
		{
			float[] mouse = new float[4]
			{
				(float)w * 0.5f,
				(float)h * 0.5f,
				0f,
				0f
			};
			int num = ((buffers[0] == null) ? 1 : 60);
			for (int i = 0; i < num; i++)
			{
				Render(w, h, 1f, time - (float)(num - 1 - i) / 30f, 1f / 30f, 30f, (int)(time * 30f) - num + i + 1, mouse, null, false);
			}
			Bitmap bitmap = new Bitmap(w, h, System.Drawing.Imaging.PixelFormat.Format32bppRgb);
			BitmapData bitmapData = bitmap.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.WriteOnly, System.Drawing.Imaging.PixelFormat.Format32bppRgb);
			GL.BindFramebuffer(36008u, fbo);
			GL.glPixelStorei(3333u, 4);
			GL.glReadPixels(0, 0, w, h, 32993u, 5121u, bitmapData.Scan0);
			bitmap.UnlockBits(bitmapData);
			bitmap.RotateFlip(RotateFlipType.Rotate180FlipX);
			return bitmap;
		}

		public double Bench(int w, int h, int frames)
		{
			float[] mouse = new float[4];
			Render(w, h, 1f, 1f, 1f / 30f, 30f, 0, mouse, null, false);
			GL.glFinish();
			Stopwatch stopwatch = Stopwatch.StartNew();
			for (int i = 0; i < frames; i++)
			{
				Render(w, h, 1f, 2f + (float)i / 30f, 1f / 30f, 30f, i, mouse, null, false);
			}
			GL.glFinish();
			return stopwatch.Elapsed.TotalMilliseconds / (double)frames;
		}

		public void Dispose()
		{
			if (rc != IntPtr.Zero)
			{
				try
				{
					Unload();
				}
				catch (Exception)
				{
				}
				GL.wglMakeCurrent(IntPtr.Zero, IntPtr.Zero);
				GL.wglDeleteContext(rc);
				rc = IntPtr.Zero;
			}
			if (dc != IntPtr.Zero)
			{
				Native.ReleaseDC(hwnd, dc);
				dc = IntPtr.Zero;
			}
		}
	}
	internal static class Saver
	{
		private class SaverForm : Form
		{
			private readonly Wall wall;

			private readonly int fps;

			private readonly float scale;

			private ISurface surface;

			public SaverForm(Rectangle bounds, Wall w, int fps, float scale)
			{
				wall = w;
				this.fps = fps;
				this.scale = scale;
				base.FormBorderStyle = FormBorderStyle.None;
				base.StartPosition = FormStartPosition.Manual;
				base.Bounds = bounds;
				base.TopMost = true;
				base.ShowInTaskbar = false;
				BackColor = System.Drawing.Color.Black;
			}

			protected override void OnShown(EventArgs e)
			{
				base.OnShown(e);
				surface = Surfaces.Create(wall.Kind, base.Handle, new Rectangle(0, 0, base.ClientSize.Width, base.ClientSize.Height), false, null);
				surface.SetLimits(fps, scale);
				surface.Show(wall);
			}

			protected override void OnFormClosed(FormClosedEventArgs e)
			{
				if (surface != null)
				{
					surface.Dispose();
				}
				base.OnFormClosed(e);
			}
		}

		private class ExitOnInput : IMessageFilter
		{
			private readonly System.Drawing.Point start = Cursor.Position;

			public bool PreFilterMessage(ref Message m)
			{
				switch (m.Msg)
				{
				case 160:
				case 512:
				{
					System.Drawing.Point position = Cursor.Position;
					if (Math.Abs(position.X - start.X) + Math.Abs(position.Y - start.Y) > 10)
					{
						System.Windows.Forms.Application.Exit();
					}
					break;
				}
				case 256:
				case 260:
				case 513:
				case 516:
				case 519:
				case 522:
					System.Windows.Forms.Application.Exit();
					break;
				}
				return false;
			}
		}

		private static Wall Pick(string appDir, Settings s, Random rng)
		{
			List<Wall> list = Library.Scan(Path.Combine(appDir, "wallpapers"));
			if (list.Count == 0)
			{
				return null;
			}
			string text = s.Get("saverWallpaper", "");
			if (text == "shuffle")
			{
				return list[rng.Next(list.Count)];
			}
			string id = ((text != "") ? text : s.Get("wallpaper", "haunted_night"));
			Wall wall = list.Find((Wall x) => x.Id == id);
			return wall ?? list[0];
		}

		public static void Run(string appDir)
		{
			Settings settings = new Settings(Path.Combine(appDir, "settings.ini"));
			Random rng = new Random();
			List<Form> list = new List<Form>();
			Screen[] allScreens = Screen.AllScreens;
			foreach (Screen screen in allScreens)
			{
				Wall wall = Pick(appDir, settings, rng);
				if (wall == null)
				{
					break;
				}
				SaverForm saverForm = new SaverForm(screen.Bounds, wall, settings.GetInt("fps", 30), (float)settings.GetInt("quality", 75) / 100f);
				list.Add(saverForm);
				saverForm.Show();
			}
			if (list.Count != 0)
			{
				System.Windows.Forms.Application.AddMessageFilter(new ExitOnInput());
				Cursor.Hide();
				System.Windows.Forms.Application.Run(new ApplicationContext());
			}
		}

		public static void Preview(string appDir, IntPtr parentHwnd)
		{
			Settings s = new Settings(Path.Combine(appDir, "settings.ini"));
			Wall wall = Pick(appDir, s, new Random());
			if (wall == null || wall.Kind == WallKind.Video)
			{
				return;
			}
			Native.RECT r;
			Native.GetClientRect(parentHwnd, out r);
			ISurface surface = Surfaces.Create(wall.Kind, parentHwnd, new Rectangle(0, 0, r.Right, r.Bottom), false, null);
			surface.SetLimits(20, 1f);
			surface.Show(wall);
			System.Windows.Forms.Timer t = new System.Windows.Forms.Timer
			{
				Interval = 500
			};
			t.Tick += delegate
			{
				if (!Native.IsWindow(parentHwnd))
				{
					t.Stop();
					surface.Dispose();
					System.Windows.Forms.Application.Exit();
				}
			};
			t.Start();
			System.Windows.Forms.Application.Run(new ApplicationContext());
		}
	}
	internal static class SaverSettings
	{
		public static void ShowDialog(string appDir)
		{
			Settings settings = new Settings(Path.Combine(appDir, "settings.ini"));
			List<Wall> list = Library.Scan(Path.Combine(appDir, "wallpapers"));
			using (Form form = new Form())
			{
				form.Text = "Driftwall Screensaver";
				form.Icon = App.MakeIcon();
				form.FormBorderStyle = FormBorderStyle.FixedDialog;
				bool maximizeBox = (form.MinimizeBox = false);
				form.MaximizeBox = maximizeBox;
				form.StartPosition = FormStartPosition.CenterScreen;
				form.ClientSize = new System.Drawing.Size(420, 150);
				form.Font = new Font("Segoe UI", 10f);
				form.Controls.Add(new System.Windows.Forms.Label
				{
					Text = "Show this when the screensaver starts:",
					Left = 16,
					Top = 16,
					Width = 380
				});
				System.Windows.Forms.ComboBox comboBox = new System.Windows.Forms.ComboBox();
				comboBox.Left = 16;
				comboBox.Top = 44;
				comboBox.Width = 388;
				comboBox.DropDownStyle = ComboBoxStyle.DropDownList;
				System.Windows.Forms.ComboBox comboBox2 = comboBox;
				comboBox2.Items.Add("Same as my desktop wallpaper");
				comboBox2.Items.Add("A random wallpaper each time");
				foreach (Wall item in list)
				{
					comboBox2.Items.Add(item.Name);
				}
				string cur = settings.Get("saverWallpaper", "");
				comboBox2.SelectedIndex = ((!(cur == "")) ? ((cur == "shuffle") ? 1 : Math.Max(0, list.FindIndex((Wall w) => w.Id == cur) + 2)) : 0);
				form.Controls.Add(comboBox2);
				System.Windows.Forms.Button button = new System.Windows.Forms.Button();
				button.Text = "OK";
				button.Left = 232;
				button.Top = 100;
				button.Width = 80;
				button.DialogResult = DialogResult.OK;
				System.Windows.Forms.Button button2 = button;
				System.Windows.Forms.Button button3 = new System.Windows.Forms.Button();
				button3.Text = "Cancel";
				button3.Left = 324;
				button3.Top = 100;
				button3.Width = 80;
				button3.DialogResult = DialogResult.Cancel;
				System.Windows.Forms.Button button4 = button3;
				form.Controls.Add(button2);
				form.Controls.Add(button4);
				form.AcceptButton = button2;
				form.CancelButton = button4;
				if (form.ShowDialog() == DialogResult.OK)
				{
					int selectedIndex = comboBox2.SelectedIndex;
					object value;
					switch (selectedIndex)
					{
					default:
						value = list[selectedIndex - 2].Id;
						break;
					case 1:
						value = "shuffle";
						break;
					case 0:
						value = "";
						break;
					}
					settings.Set("saverWallpaper", value);
				}
			}
		}
	}
	internal class SplashForm : Form
	{
		private const int Seconds = 3700;

		private readonly string appDir;

		private GLSurface surface;

		[DllImport("dwmapi.dll")]
		private static extern int DwmSetWindowAttribute(IntPtr h, int attr, ref int value, int size);

		public static void Launch(string appDir)
		{
			try
			{
				if (File.Exists(Path.Combine(appDir, "splash.glsl")))
				{
					new SplashForm(appDir).Show();
				}
			}
			catch (Exception ex)
			{
				Log.Write("splash: " + ex.Message);
			}
		}

		private SplashForm(string appDir)
		{
			this.appDir = appDir;
			float num;
			using (Graphics graphics = Graphics.FromHwnd(IntPtr.Zero))
			{
				num = graphics.DpiX / 96f;
			}
			base.FormBorderStyle = FormBorderStyle.None;
			base.StartPosition = FormStartPosition.CenterScreen;
			base.ClientSize = new System.Drawing.Size((int)(800f * num), (int)(450f * num));
			base.TopMost = true;
			base.ShowInTaskbar = false;
			BackColor = System.Drawing.Color.Black;
			Text = "Driftwall";
			Cursor = Cursors.Hand;
		}

		protected override void OnShown(EventArgs e)
		{
			base.OnShown(e);
			int value = 2;
			try
			{
				DwmSetWindowAttribute(base.Handle, 33, ref value, 4);
			}
			catch (Exception)
			{
			}
			string text = Path.Combine(appDir, "cache");
			Directory.CreateDirectory(text);
			string text2 = Path.Combine(text, "splash_title.png");
			try
			{
				DrawTitle(text2);
			}
			catch (Exception ex2)
			{
				Log.Write("splash title: " + ex2.Message);
			}
			surface = new GLSurface(base.Handle, new Rectangle(0, 0, base.ClientSize.Width, base.ClientSize.Height), false, null);
			surface.SetLimits(60, 1f);
			surface.ShowScene(Library.BuildFile(Path.Combine(appDir, "splash.glsl"), Path.Combine(appDir, "wallpapers"), File.Exists(text2) ? text2 : null));
			System.Windows.Forms.Timer t = new System.Windows.Forms.Timer
			{
				Interval = 3700
			};
			t.Tick += delegate
			{
				t.Stop();
				Close();
			};
			t.Start();
		}

		protected override void OnClick(EventArgs e)
		{
			Close();
		}

		protected override void OnFormClosed(FormClosedEventArgs e)
		{
			if (surface != null)
			{
				surface.Dispose();
			}
			base.OnFormClosed(e);
		}

		internal static void DrawTitle(string path)
		{
			using (Bitmap bitmap = new Bitmap(1200, 500, System.Drawing.Imaging.PixelFormat.Format32bppArgb))
			{
				using (Graphics graphics = Graphics.FromImage(bitmap))
				{
					graphics.SmoothingMode = SmoothingMode.AntiAlias;
					graphics.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
					graphics.Clear(System.Drawing.Color.Transparent);
					System.Drawing.Color color = System.Drawing.Color.FromArgb(255, 23, 18, 20);
					using (GraphicsPath graphicsPath = new GraphicsPath())
					{
						using (System.Drawing.FontFamily family = new System.Drawing.FontFamily("Segoe UI Black"))
						{
							graphicsPath.AddString("DRIFTWALL", family, 0, 168f, new System.Drawing.Point(10, 0), StringFormat.GenericDefault);
							using (System.Drawing.Drawing2D.Matrix matrix = new System.Drawing.Drawing2D.Matrix())
							{
								matrix.Translate(8f, 8f);
							}
							System.Drawing.Pen pen = new System.Drawing.Pen(color, 22f);
							pen.LineJoin = LineJoin.Round;
							using (System.Drawing.Pen pen2 = pen)
							{
								graphics.DrawPath(pen2, graphicsPath);
							}
							using (System.Drawing.Drawing2D.LinearGradientBrush brush = new System.Drawing.Drawing2D.LinearGradientBrush(new Rectangle(0, 30, 1200, 170), System.Drawing.Color.FromArgb(255, 255, 214, 120), System.Drawing.Color.FromArgb(255, 245, 120, 40), 90f))
							{
								graphics.FillPath(brush, graphicsPath);
							}
						}
					}
					DrawLine(graphics, "animated wallpapers", "Segoe UI Semibold", 46f, System.Drawing.FontStyle.Regular, System.Drawing.Color.FromArgb(255, 205, 190, 240), 230, color);
					DrawLine(graphics, "make your own scenes", "Segoe UI Black", 54f, System.Drawing.FontStyle.Regular, System.Drawing.Color.FromArgb(255, 250, 200, 80), 318, color);
					DrawLine(graphics, "drop a shader in the wallpapers folder", "Segoe UI Semibold", 40f, System.Drawing.FontStyle.Italic, System.Drawing.Color.FromArgb(255, 245, 238, 222), 402, color);
					bitmap.Save(path, ImageFormat.Png);
				}
			}
		}

		private static void DrawLine(Graphics g, string text, string font, float size, System.Drawing.FontStyle style, System.Drawing.Color color, int y, System.Drawing.Color ink)
		{
			using (GraphicsPath graphicsPath = new GraphicsPath())
			{
				using (System.Drawing.FontFamily family = new System.Drawing.FontFamily(font))
				{
					graphicsPath.AddString(text, family, (int)style, size, new System.Drawing.Point(18, y), StringFormat.GenericDefault);
					System.Drawing.Pen pen = new System.Drawing.Pen(ink, 10f);
					pen.LineJoin = LineJoin.Round;
					using (System.Drawing.Pen pen2 = pen)
					{
						g.DrawPath(pen2, graphicsPath);
					}
					using (SolidBrush brush = new SolidBrush(color))
					{
						g.FillPath(brush, graphicsPath);
					}
				}
			}
		}
	}
	internal class Settings
	{
		private readonly Dictionary<string, string> values = new Dictionary<string, string>();

		private readonly string file;

		public Settings(string file)
		{
			this.file = file;
			if (!File.Exists(file))
			{
				return;
			}
			string[] array = File.ReadAllLines(file);
			foreach (string text in array)
			{
				int num = text.IndexOf('=');
				if (num > 0)
				{
					values[text.Substring(0, num).Trim()] = text.Substring(num + 1).Trim();
				}
			}
		}

		public string Get(string key, string def)
		{
			string value;
			if (!values.TryGetValue(key, out value))
			{
				return def;
			}
			return value;
		}

		public int GetInt(string key, int def)
		{
			int result;
			if (!int.TryParse(Get(key, ""), NumberStyles.Integer, CultureInfo.InvariantCulture, out result))
			{
				return def;
			}
			return result;
		}

		public bool GetBool(string key, bool def)
		{
			string text = Get(key, "");
			if (text == "1")
			{
				return true;
			}
			if (text == "0")
			{
				return false;
			}
			return def;
		}

		public void Remove(string key)
		{
			if (values.Remove(key))
			{
				Save();
			}
		}

		public void Set(string key, object value)
		{
			values[key] = ((!(value is bool)) ? Convert.ToString(value, CultureInfo.InvariantCulture) : (((bool)value) ? "1" : "0"));
			Save();
		}

		private void Save()
		{
			try
			{
				StringBuilder stringBuilder = new StringBuilder();
				foreach (KeyValuePair<string, string> value in values)
				{
					stringBuilder.AppendLine(value.Key + "=" + value.Value);
				}
				File.WriteAllText(file, stringBuilder.ToString());
			}
			catch (Exception ex)
			{
				Log.Write("settings save failed: " + ex.Message);
			}
		}
	}
	internal static class Log
	{
		private static string file;

		private static readonly object gate = new object();

		public static string FilePath
		{
			get
			{
				return file;
			}
		}

		public static void Init(string dir, string name)
		{
			file = Path.Combine(dir, name);
			try
			{
				if (File.Exists(file) && new FileInfo(file).Length > 524288)
				{
					File.Delete(file);
				}
			}
			catch (IOException)
			{
			}
		}

		public static void Write(string msg)
		{
			if (file == null)
			{
				return;
			}
			lock (gate)
			{
				try
				{
					File.AppendAllText(file, DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + "  " + msg + Environment.NewLine);
				}
				catch (IOException)
				{
				}
				catch (UnauthorizedAccessException)
				{
				}
			}
		}
	}
	internal interface ISurface : IDisposable
	{
		IntPtr Handle { get; }

		WallKind Kind { get; }

		bool Paused { set; }

		void Show(Wall w);

		void Place(Rectangle r);

		void SetLimits(int fps, float scale);

		void SetSafeRect(float[] r);

		void SetTimeOffset(double seconds);

		void RequestFrame();
	}
	internal static class Surfaces
	{
		public static ISurface Create(WallKind kind, IntPtr parent, Rectangle r, bool layered, Action<string, string> onError)
		{
			if (kind == WallKind.Video)
			{
				return new VideoSurface(parent, r, layered);
			}
			return new GLSurface(parent, r, layered, onError);
		}

		public static void ApplyLayered(IntPtr h)
		{
			int windowLong = Native.GetWindowLong(h, -20);
			Native.SetWindowLong(h, -20, windowLong | 0x80000);
			Native.SetLayeredWindowAttributes(h, 0u, byte.MaxValue, 2u);
		}
	}
	internal class GLSurface : ISurface, IDisposable
	{
		private readonly WallWindow win;

		private readonly Engine engine;

		public IntPtr Handle
		{
			get
			{
				return win.Handle;
			}
		}

		public WallKind Kind
		{
			get
			{
				return WallKind.Shader;
			}
		}

		public Engine Engine
		{
			get
			{
				return engine;
			}
		}

		public bool Paused
		{
			set
			{
				engine.Paused = value;
			}
		}

		public GLSurface(IntPtr parent, Rectangle r, bool layered, Action<string, string> onError)
		{
			win = new WallWindow();
			try
			{
				win.Create(parent, r, layered);
			}
			catch (Win32Exception)
			{
				if (!layered)
				{
					throw;
				}
				Log.Write("layered window failed, retrying without");
				win = new WallWindow();
				win.Create(parent, r, false);
			}
			engine = new Engine(win.Handle, r.Width, r.Height);
			engine.Error = onError;
			engine.Start();
		}

		public void Show(Wall w)
		{
			try
			{
				engine.SetScene(Library.Build(w));
			}
			catch (Exception ex)
			{
				Log.Write("could not load " + w.Name + ": " + ex.Message);
				if (engine.Error != null)
				{
					engine.Error(w.Name, ex.Message);
				}
			}
		}

		public void ShowScene(Scene s)
		{
			engine.SetScene(s);
		}

		public void Place(Rectangle r)
		{
			Native.SetWindowPos(win.Handle, IntPtr.Zero, r.X, r.Y, r.Width, r.Height, 20u);
			engine.Width = r.Width;
			engine.Height = r.Height;
			engine.RequestFrame();
		}

		public void SetLimits(int fps, float scale)
		{
			engine.Fps = fps;
			engine.Scale = scale;
		}

		public void SetSafeRect(float[] r)
		{
			engine.SetSafeRect(r);
		}

		public void SetTimeOffset(double seconds)
		{
			engine.TimeOffset = seconds;
		}

		public void RequestFrame()
		{
			engine.RequestFrame();
		}

		public void Dispose()
		{
			engine.Stop();
			win.DestroyHandle();
		}
	}
	internal class VideoSurface : ISurface, IDisposable
	{
		private readonly HwndSource source;

		private readonly MediaElement media;

		private bool paused;

		private bool playing;

		public IntPtr Handle
		{
			get
			{
				return source.Handle;
			}
		}

		public WallKind Kind
		{
			get
			{
				return WallKind.Video;
			}
		}

		public bool Paused
		{
			set
			{
				paused = value;
				Update();
			}
		}

		public VideoSurface(IntPtr parent, Rectangle r, bool layered)
		{
			source = new HwndSource(new HwndSourceParameters("DriftwallVideo", r.Width, r.Height)
			{
				ParentWindow = parent,
				WindowStyle = 1409286144,
				ExtendedWindowStyle = 134217728,
				PositionX = r.X,
				PositionY = r.Y
			});
			if (layered)
			{
				Surfaces.ApplyLayered(source.Handle);
			}
			media = new MediaElement();
			media.LoadedBehavior = MediaState.Manual;
			media.UnloadedBehavior = MediaState.Manual;
			media.Stretch = Stretch.UniformToFill;
			media.IsMuted = true;
			media.Volume = 0.0;
			media.MediaEnded += delegate
			{
				media.Position = TimeSpan.Zero;
				media.Play();
			};
			media.MediaFailed += delegate(object s, ExceptionRoutedEventArgs e)
			{
				Log.Write("video failed: " + e.ErrorException.Message);
			};
			Grid rootVisual = new Grid
			{
				Background = System.Windows.Media.Brushes.Black,
				Children = { (UIElement)media }
			};
			source.RootVisual = rootVisual;
		}

		public void Show(Wall w)
		{
			media.Source = new Uri(w.FilePath);
			playing = false;
			Update();
		}

		private void Update()
		{
			if (!(media.Source == null))
			{
				if (paused && playing)
				{
					media.Pause();
					playing = false;
				}
				else if (!paused && !playing)
				{
					media.Play();
					playing = true;
				}
			}
		}

		public void Place(Rectangle r)
		{
			Native.SetWindowPos(source.Handle, IntPtr.Zero, r.X, r.Y, r.Width, r.Height, 20u);
		}

		public void SetLimits(int fps, float scale)
		{
		}

		public void SetSafeRect(float[] r)
		{
		}

		public void SetTimeOffset(double seconds)
		{
		}

		public void RequestFrame()
		{
		}

		public void Dispose()
		{
			media.Stop();
			media.Close();
			source.Dispose();
		}
	}
}