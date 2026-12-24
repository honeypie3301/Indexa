using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Net;
using System.Net.Sockets;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

namespace IndexaDesktop
{
    internal sealed class BrowserMatch
    {
        public string Name;
        public string Path;
    }

    internal static class Program
    {
        private static readonly Dictionary<string, byte[]> Assets = new Dictionary<string, byte[]>(StringComparer.OrdinalIgnoreCase);
        private static readonly string SessionToken = Guid.NewGuid().ToString("N");
        private static volatile bool _running = true;
        private static volatile bool _memoryMonitorStop;
        private static TcpListener _listener;
        private static string _appUrl;
        private static string _tempProfileDir;
        private static string _allowedRootDir = "";

        private const int WM_SETICON = 0x0080;
        private static readonly IntPtr ICON_SMALL = new IntPtr(0);
        private static readonly IntPtr ICON_BIG = new IntPtr(1);

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        private static extern uint PrivateExtractIcons(string lpszFile, int nIconIndex, int cxIcon, int cyIcon, out IntPtr phicon, out uint piconid, uint nIcons, uint flags);
        [DllImport("user32.dll", CharSet = CharSet.Auto)]
        private static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr wParam, IntPtr lParam);
        [DllImport("user32.dll")]
        private static extern bool DestroyIcon(IntPtr hIcon);
        [DllImport("user32.dll")]
        private static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);
        private delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
        [DllImport("user32.dll")]
        private static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);
        [DllImport("user32.dll")]
        private static extern bool IsWindowVisible(IntPtr hWnd);
        [DllImport("kernel32.dll")]
        private static extern IntPtr GetCurrentProcess();
        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern bool SetProcessWorkingSetSizeEx(IntPtr hProcess, IntPtr dwMinimumWorkingSetSize, IntPtr dwMaximumWorkingSetSize, uint flags);

        [STAThread]
        private static void Main()
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            LoadEmbeddedAssets();

            _listener = new TcpListener(IPAddress.Loopback, 0);
            _listener.Start();
            int port = ((IPEndPoint)_listener.LocalEndpoint).Port;
            _appUrl = "http://127.0.0.1:" + port + "/?autostart=1";

            Thread serverThread = new Thread(ServerLoop);
            serverThread.IsBackground = true;
            serverThread.Start();

            BrowserMatch browser = FindChromiumBrowser();
            bool needControlWindow = true;
            if (browser != null)
            {
                try
                {
                    _tempProfileDir = Path.Combine(Path.GetTempPath(), "indexa-profile-" + Guid.NewGuid().ToString("N"));
                    Directory.CreateDirectory(_tempProfileDir);

                    ProcessStartInfo psi = new ProcessStartInfo();
                    psi.FileName = browser.Path;
                    psi.Arguments = string.Format(
                        "--app={0} --user-data-dir=\"{1}\" --no-first-run --no-default-browser-check --window-size=1280,860 " +
                        "--disable-gpu --enable-low-end-device-mode --renderer-process-limit=1 --process-per-site " +
                        "--aggressive-cache-discard --disk-cache-size=1 --media-cache-size=1 " +
                        "--disable-extensions --disable-plugins --disable-background-networking --disable-sync " +
                        "--disable-component-update --disable-default-apps --no-report-upload --no-pings " +
                        "--disable-breakpad --disable-crash-reporter --disable-domain-reliability --disable-speech-api " +
                        "--js-flags=\"--optimize-for-size --max-old-space-size=128\" " +
                        "--disable-features=TranslateUI,OptimizationHints,MediaRouter,DialMediaRouteProvider,SpareRendererForSitePerProcess,BackForwardCache,Prerender2,InterestFeedContentSuggestions,msEdgeSidebarV2,msHubSearch,msEdgeShoppingAssist,msCollections,msEdgeWorkspaces,msImplicitSignin,msEdgeMiniMenu",
                        _appUrl,
                        _tempProfileDir);
                    psi.UseShellExecute = false;

                    DateTime started = DateTime.UtcNow;
                    Process proc = Process.Start(psi);
                    if (proc != null)
                    {
                        _memoryMonitorStop = false;
                        Thread iconThread = new Thread(delegate() { ApplyIconToBrowserWindow(proc); });
                        iconThread.IsBackground = true;
                        iconThread.Start();
                        Thread memThread = new Thread(MemoryWatchLoop);
                        memThread.IsBackground = true;
                        memThread.Start();
                        proc.WaitForExit();
                        _memoryMonitorStop = true;
                        if ((DateTime.UtcNow - started).TotalMilliseconds >= 2500)
                        {
                            needControlWindow = false;
                        }
                    }
                }
                catch
                {
                    needControlWindow = true;
                }
            }

            if (needControlWindow)
            {
                try
                {
                    Process.Start(new ProcessStartInfo(_appUrl) { UseShellExecute = true });
                }
                catch { }
                Application.Run(new HostForm(_appUrl));
            }
            Shutdown();
        }

        private static void Shutdown()
        {
            _running = false;
            _memoryMonitorStop = true;
            try { if (_listener != null) _listener.Stop(); } catch { }
            if (!string.IsNullOrEmpty(_tempProfileDir))
            {
                for (int i = 0; i < 5; i++)
                {
                    try
                    {
                        if (Directory.Exists(_tempProfileDir)) Directory.Delete(_tempProfileDir, true);
                        break;
                    }
                    catch { Thread.Sleep(150); }
                }
            }
        }

        private static void TrimSelfMemory()
        {
            try
            {
                GC.Collect(1, GCCollectionMode.Optimized, false);
                SetProcessWorkingSetSizeEx(GetCurrentProcess(), new IntPtr(-1), new IntPtr(-1), 0);
            }
            catch { }
        }

        private static void MemoryWatchLoop()
        {
            while (!_memoryMonitorStop)
            {
                Thread.Sleep(15000);
                if (_memoryMonitorStop) break;
                TrimSelfMemory();
            }
        }

        private static void ApplyIconToBrowserWindow(Process browserProc)
        {
            string exePath = Assembly.GetExecutingAssembly().Location;
            IntPtr hBig = IntPtr.Zero;
            IntPtr hSmall = IntPtr.Zero;
            uint iconId;
            try
            {
                PrivateExtractIcons(exePath, 0, 32, 32, out hBig, out iconId, 1, 0);
                PrivateExtractIcons(exePath, 0, 16, 16, out hSmall, out iconId, 1, 0);
                if (hBig == IntPtr.Zero && hSmall == IntPtr.Zero) return;

                uint targetPid = (uint)browserProc.Id;
                for (int attempt = 0; attempt < 30 && !_memoryMonitorStop; attempt++)
                {
                    bool found = false;
                    EnumWindows(delegate(IntPtr hWnd, IntPtr lParam)
                    {
                        if (!IsWindowVisible(hWnd)) return true;
                        uint pid;
                        GetWindowThreadProcessId(hWnd, out pid);
                        if (pid == targetPid)
                        {
                            if (hBig != IntPtr.Zero) SendMessage(hWnd, WM_SETICON, ICON_BIG, hBig);
                            if (hSmall != IntPtr.Zero) SendMessage(hWnd, WM_SETICON, ICON_SMALL, hSmall);
                            found = true;
                        }
                        return true;
                    }, IntPtr.Zero);
                    if (found && attempt >= 4) break;
                    Thread.Sleep(350);
                }
            }
            catch { }
            finally
            {
                if (hBig != IntPtr.Zero) DestroyIcon(hBig);
                if (hSmall != IntPtr.Zero) DestroyIcon(hSmall);
            }
        }

        private static BrowserMatch FindChromiumBrowser()
        {
            string[] candidates = new string[]
            {
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86), @"Microsoft\Edge\Application\msedge.exe"),
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), @"Microsoft\Edge\Application\msedge.exe"),
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), @"Google\Chrome\Application\chrome.exe"),
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86), @"Google\Chrome\Application\chrome.exe"),
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"Google\Chrome\Application\chrome.exe"),
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), @"BraveSoftware\Brave-Browser\Application\brave.exe")
            };
            foreach (string p in candidates)
            {
                if (File.Exists(p))
                {
                    return new BrowserMatch { Name = Path.GetFileNameWithoutExtension(p), Path = p };
                }
            }
            return null;
        }

        private static void LoadEmbeddedAssets()
        {
            Assembly asm = Assembly.GetExecutingAssembly();
            using (Stream resStream = asm.GetManifestResourceStream("Indexa.app.zip"))
            {
                if (resStream == null)
                {
                    throw new InvalidOperationException("Embedded resource Indexa.app.zip not found.");
                }
                using (ZipArchive archive = new ZipArchive(resStream, ZipArchiveMode.Read))
                {
                    foreach (ZipArchiveEntry entry in archive.Entries)
                    {
                        if (string.IsNullOrEmpty(entry.Name)) continue;
                        string key = entry.FullName.Replace('\\', '/').TrimStart('/');
                        using (Stream es = entry.Open())
                        using (MemoryStream ms = new MemoryStream())
                        {
                            es.CopyTo(ms);
                            Assets[key] = ms.ToArray();
                        }
                    }
                }
            }
        }

        private static void ServerLoop()
        {
            while (_running)
            {
                TcpClient client = null;
                try { client = _listener.AcceptTcpClient(); }
                catch
                {
                    if (!_running) break;
                    continue;
                }
                ThreadPool.QueueUserWorkItem(delegate(object state) { HandleClient((TcpClient)state); }, client);
            }
        }

        private static bool HasValidToken(Dictionary<string, string> headers, Dictionary<string, string> query)
        {
            string val;
            if (headers.TryGetValue("X-Indexa-Token", out val) && string.Equals(val, SessionToken, StringComparison.Ordinal)) return true;
            if (query.TryGetValue("t", out val) && string.Equals(val, SessionToken, StringComparison.Ordinal)) return true;
            return false;
        }

        private static bool IsRelevantSaveFile(string relPath)
        {
            string p = relPath.Replace('\\', '/');
            if (p.EndsWith(".sqlite", StringComparison.OrdinalIgnoreCase) ||
                p.EndsWith(".sqlite3", StringComparison.OrdinalIgnoreCase) ||
                p.EndsWith(".db", StringComparison.OrdinalIgnoreCase) ||
                p.EndsWith(".db-wal", StringComparison.OrdinalIgnoreCase) ||
                p.EndsWith(".db-shm", StringComparison.OrdinalIgnoreCase))
            {
                return true;
            }
            string lower = p.ToLowerInvariant();
            if (lower == "level.dat") return true;
            if (lower.EndsWith(".mca") || lower.EndsWith(".toml") || lower.EndsWith(".zip") || lower.EndsWith(".snbt")) return true;
            if ((lower.StartsWith("advancements/") || lower.StartsWith("stats/")) && lower.EndsWith(".json")) return true;
            if (lower.StartsWith("playerdata/") && lower.EndsWith(".dat") && !lower.EndsWith("_old.dat")) return true;
            if (lower.StartsWith("data/") && lower.EndsWith(".dat") && !System.Text.RegularExpressions.Regex.IsMatch(lower, @"^data/map_\d+\.dat$")) return true;
            if (lower.StartsWith("dimensions/") || lower.StartsWith("datapacks/") || lower.StartsWith("ftbquests/") || lower.StartsWith("ftbchunks/")) return true;
            return false;
        }

        private static string PickSaveJson()
        {
            string selected = null;
            Thread sta = new Thread(delegate()
            {
                using (FolderBrowserDialog dlg = new FolderBrowserDialog())
                {
                    dlg.Description = "Select a Minecraft Java 1.13+ save folder";
                    dlg.ShowNewFolderButton = false;
                    string mcSaves = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), @".minecraft\saves");
                    if (Directory.Exists(mcSaves)) dlg.SelectedPath = mcSaves;
                    if (dlg.ShowDialog() == DialogResult.OK)
                    {
                        selected = dlg.SelectedPath;
                    }
                }
            });
            sta.SetApartmentState(ApartmentState.STA);
            sta.Start();
            sta.Join();

            if (string.IsNullOrEmpty(selected) || !Directory.Exists(selected))
            {
                return "{\"cancelled\":true}";
            }

            _allowedRootDir = Path.GetFullPath(selected);
            StringBuilder sb = new StringBuilder(4096);
            sb.Append("{\"cancelled\":false,\"rootDir\":\"");
            sb.Append(EscapeJson(_allowedRootDir));
            sb.Append("\",\"files\":[");
            bool first = true;
            int rootLen = _allowedRootDir.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar).Length + 1;
            try
            {
                foreach (string fullPath in Directory.EnumerateFiles(_allowedRootDir, "*", SearchOption.AllDirectories))
                {
                    if (fullPath.Length <= rootLen) continue;
                    string rel = fullPath.Substring(rootLen).Replace('\\', '/');
                    if (!IsRelevantSaveFile(rel)) continue;
                    long size = 0;
                    try { size = new FileInfo(fullPath).Length; } catch { }
                    if (!first) sb.Append(',');
                    first = false;
                    sb.Append("{\"path\":\"").Append(EscapeJson(rel)).Append("\",\"size\":").Append(size).Append('}');
                }
            }
            catch { }
            sb.Append("]}");
            return sb.ToString();
        }

        private static string EscapeJson(string s)
        {
            return s.Replace("\\", "\\\\").Replace("\"", "\\\"").Replace("\r", "\\r").Replace("\n", "\\n");
        }

        private static void HandleClient(TcpClient client)
        {
            using (client)
            {
                client.ReceiveTimeout = 15000;
                client.SendTimeout = 30000;
                try
                {
                    NetworkStream stream = client.GetStream();
                    string headerText = ReadHttpHeaders(stream);
                    if (string.IsNullOrEmpty(headerText)) return;
                    string[] lines = headerText.Split(new string[] { "\r\n" }, StringSplitOptions.None);
                    if (lines.Length == 0) return;
                    string[] reqParts = lines[0].Split(' ');
                    if (reqParts.Length < 2) return;
                    string method = reqParts[0].ToUpperInvariant();
                    string rawTarget = reqParts[1];
                    string path = rawTarget;
                    string query = "";
                    int qIdx = rawTarget.IndexOf('?');
                    if (qIdx >= 0)
                    {
                        path = rawTarget.Substring(0, qIdx);
                        query = rawTarget.Substring(qIdx + 1);
                    }

                    Dictionary<string, string> headers = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
                    for (int i = 1; i < lines.Length; i++)
                    {
                        int colon = lines[i].IndexOf(':');
                        if (colon > 0) headers[lines[i].Substring(0, colon).Trim()] = lines[i].Substring(colon + 1).Trim();
                    }
                    Dictionary<string, string> queryMap = ParseQueryString(query);

                    if (method == "OPTIONS")
                    {
                        SendResponse(stream, 204, "No Content", "text/plain", new byte[0], "no-store");
                        return;
                    }

                    if (string.Equals(path, "/api/pick-save", StringComparison.OrdinalIgnoreCase))
                    {
                        if (!HasValidToken(headers, queryMap))
                        {
                            SendText(stream, 403, "Forbidden", "application/json; charset=utf-8", "{\"error\":\"forbidden\"}");
                            return;
                        }
                        SendText(stream, 200, "OK", "application/json; charset=utf-8", PickSaveJson());
                        TrimSelfMemory();
                        return;
                    }

                    if (string.Equals(path, "/api/read-file", StringComparison.OrdinalIgnoreCase))
                    {
                        if (!HasValidToken(headers, queryMap))
                        {
                            SendText(stream, 403, "Forbidden", "text/plain", "Forbidden");
                            return;
                        }
                        string relPath;
                        if (!queryMap.TryGetValue("path", out relPath) || string.IsNullOrEmpty(relPath) || string.IsNullOrEmpty(_allowedRootDir))
                        {
                            SendText(stream, 400, "Bad Request", "text/plain", "Missing path");
                            return;
                        }
                        string combined = Path.GetFullPath(Path.Combine(_allowedRootDir, relPath.Replace('/', Path.DirectorySeparatorChar)));
                        string normRoot = _allowedRootDir.TrimEnd(Path.DirectorySeparatorChar) + Path.DirectorySeparatorChar;
                        if (!combined.StartsWith(normRoot, StringComparison.OrdinalIgnoreCase) || !File.Exists(combined))
                        {
                            SendText(stream, 404, "Not Found", "text/plain", "Not Found");
                            return;
                        }
                        if (combined.EndsWith(".sqlite", StringComparison.OrdinalIgnoreCase) ||
                            combined.EndsWith(".sqlite3", StringComparison.OrdinalIgnoreCase) ||
                            combined.EndsWith(".db", StringComparison.OrdinalIgnoreCase))
                        {
                            SendResponse(stream, 200, "OK", "application/octet-stream", new byte[0], "no-store");
                            return;
                        }
                        byte[] bytes = File.ReadAllBytes(combined);
                        SendResponse(stream, 200, "OK", "application/octet-stream", bytes, "no-store");
                        return;
                    }

                    string assetKey = Uri.UnescapeDataString(path).TrimStart('/');
                    if (string.IsNullOrEmpty(assetKey)) assetKey = "index.html";
                    byte[] payload;
                    if (!Assets.TryGetValue(assetKey, out payload))
                    {
                        if (!assetKey.Contains(".") && Assets.TryGetValue("index.html", out payload))
                        {
                            assetKey = "index.html";
                        }
                        else
                        {
                            SendText(stream, 404, "Not Found", "text/plain", "Not Found");
                            return;
                        }
                    }

                    if (string.Equals(assetKey, "index.html", StringComparison.OrdinalIgnoreCase))
                    {
                        string html = Encoding.UTF8.GetString(payload);
                        string inject = "<script>window.__INDEXA_DESKTOP__=true;window.__INDEXA_TOKEN__=\"" + SessionToken + "\";</script>";
                        int headClose = html.IndexOf("</head>", StringComparison.OrdinalIgnoreCase);
                        html = headClose >= 0 ? html.Substring(0, headClose) + inject + html.Substring(headClose) : inject + html;
                        SendText(stream, 200, "OK", "text/html; charset=utf-8", html);
                        return;
                    }

                    string mime = GetMimeType(assetKey);
                    string cache = assetKey.StartsWith("assets/", StringComparison.OrdinalIgnoreCase) ? "public, max-age=31536000, immutable" : "no-store";
                    SendResponse(stream, 200, "OK", mime, payload, cache);
                }
                catch { }
            }
        }

        private static string ReadHttpHeaders(NetworkStream stream)
        {
            List<byte> buf = new List<byte>(1024);
            byte[] one = new byte[1];
            int match = 0;
            while (buf.Count < 32768)
            {
                int r = stream.Read(one, 0, 1);
                if (r <= 0) break;
                byte b = one[0];
                buf.Add(b);
                if ((match == 0 || match == 2) && b == 13) match++;
                else if ((match == 1 || match == 3) && b == 10)
                {
                    match++;
                    if (match == 4) break;
                }
                else match = b == 13 ? 1 : 0;
            }
            return Encoding.ASCII.GetString(buf.ToArray());
        }

        private static Dictionary<string, string> ParseQueryString(string query)
        {
            Dictionary<string, string> dict = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            if (string.IsNullOrEmpty(query)) return dict;
            foreach (string part in query.Split('&'))
            {
                if (string.IsNullOrEmpty(part)) continue;
                int eq = part.IndexOf('=');
                if (eq >= 0)
                {
                    string k = Uri.UnescapeDataString(part.Substring(0, eq).Replace('+', ' '));
                    string v = Uri.UnescapeDataString(part.Substring(eq + 1).Replace('+', ' '));
                    dict[k] = v;
                }
            }
            return dict;
        }

        private static string GetMimeType(string path)
        {
            string ext = Path.GetExtension(path).ToLowerInvariant();
            switch (ext)
            {
                case ".html": return "text/html; charset=utf-8";
                case ".js": return "application/javascript; charset=utf-8";
                case ".css": return "text/css; charset=utf-8";
                case ".svg": return "image/svg+xml";
                case ".png": return "image/png";
                case ".ico": return "image/x-icon";
                case ".json": return "application/json; charset=utf-8";
                case ".bat": return "application/octet-stream";
                default: return "application/octet-stream";
            }
        }

        private static void SendText(NetworkStream stream, int code, string reason, string contentType, string body)
        {
            SendResponse(stream, code, reason, contentType, Encoding.UTF8.GetBytes(body), "no-store");
        }

        private static void SendResponse(NetworkStream stream, int code, string reason, string contentType, byte[] body, string cacheControl)
        {
            string header = string.Format(
                "HTTP/1.1 {0} {1}\r\nContent-Type: {2}\r\nContent-Length: {3}\r\nCache-Control: {4}\r\nConnection: close\r\n\r\n",
                code, reason, contentType, body.Length, cacheControl);
            byte[] headerBytes = Encoding.ASCII.GetBytes(header);
            stream.Write(headerBytes, 0, headerBytes.Length);
            if (body.Length > 0) stream.Write(body, 0, body.Length);
            stream.Flush();
        }
    }

    internal sealed class HostForm : Form
    {
        public HostForm(string url)
        {
            Text = "Indexa Desktop";
            Width = 380;
            Height = 140;
            BackColor = Color.Black;
            ForeColor = Color.White;
            FormBorderStyle = FormBorderStyle.FixedDialog;
            MaximizeBox = false;
            StartPosition = FormStartPosition.CenterScreen;
            Label lbl = new Label
            {
                Text = "Indexa is running in your default browser.\nClose this window to stop the local bridge.",
                Dock = DockStyle.Fill,
                TextAlign = ContentAlignment.MiddleCenter,
                ForeColor = Color.LightGray,
                BackColor = Color.Black
            };
            Controls.Add(lbl);
        }
    }
}
