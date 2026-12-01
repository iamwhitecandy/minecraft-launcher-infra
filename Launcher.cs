using System;
using System.ComponentModel;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Net;
using System.Reflection;
using System.Threading;
using System.Windows.Forms;

[assembly: AssemblyTitle("GravitLauncher")]
[assembly: AssemblyDescription("GravitLauncher Client Bootstrapper for Minecraft")]
[assembly: AssemblyCompany("GravitLauncher")]
[assembly: AssemblyProduct("GravitLauncher")]
[assembly: AssemblyVersion("5.7.12.0")]
[assembly: AssemblyFileVersion("5.7.12.0")]

namespace GravitLauncher
{
    public class DownloaderForm : Form
    {
        private ProgressBar progressBar;
        private Label statusLabel;
        private Label percentLabel;
        private string zipPath;
        private string extractDir;
        private string downloadUrl;
        private bool downloadCompleted = false;
        private Exception downloadError = null;

        public DownloaderForm(string downloadUrl, string zipPath, string extractDir)
        {
            this.downloadUrl = downloadUrl;
            this.zipPath = zipPath;
            this.extractDir = extractDir;

            this.Text = "GravitLauncher - Первоначальная настройка";
            this.Size = new Size(460, 170);
            this.FormBorderStyle = FormBorderStyle.FixedDialog;
            this.MaximizeBox = false;
            this.MinimizeBox = false;
            this.StartPosition = FormStartPosition.CenterScreen;
            this.BackColor = Color.FromArgb(32, 34, 37);
            this.ForeColor = Color.White;
            this.Font = new Font("Segoe UI", 9F, FontStyle.Regular, GraphicsUnit.Point);

            statusLabel = new Label()
            {
                Text = "Загрузка компонентов Java 21 (JavaFX Runtime)...",
                Location = new Point(20, 20),
                Size = new Size(400, 25),
                ForeColor = Color.FromArgb(220, 221, 222)
            };

            progressBar = new ProgressBar()
            {
                Location = new Point(20, 50),
                Size = new Size(400, 24),
                Minimum = 0,
                Maximum = 100,
                Value = 0
            };

            percentLabel = new Label()
            {
                Text = "0% (0.0 MB / 0.0 MB)",
                Location = new Point(20, 85),
                Size = new Size(400, 20),
                ForeColor = Color.FromArgb(142, 146, 151),
                TextAlign = ContentAlignment.TopRight
            };

            this.Controls.Add(statusLabel);
            this.Controls.Add(progressBar);
            this.Controls.Add(percentLabel);

            this.Shown += DownloaderForm_Shown;
        }

        private void DownloaderForm_Shown(object sender, EventArgs e)
        {
            Thread t = new Thread(StartDownload);
            t.IsBackground = true;
            t.Start();
        }

        private void StartDownload()
        {
            try
            {
                ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12 | SecurityProtocolType.Tls11 | SecurityProtocolType.Tls;

                using (WebClient client = new WebClient())
                {
                    client.DownloadProgressChanged += (s, ev) =>
                    {
                        this.BeginInvoke(new Action(() =>
                        {
                            progressBar.Value = ev.ProgressPercentage;
                            double received = ev.BytesReceived / (1024.0 * 1024.0);
                            double total = ev.TotalBytesToReceive / (1024.0 * 1024.0);
                            percentLabel.Text = string.Format("{0}% ({1:F1} MB / {2:F1} MB)", ev.ProgressPercentage, received, total);
                        }));
                    };

                    client.DownloadFileCompleted += (s, ev) =>
                    {
                        if (ev.Error != null)
                        {
                            downloadError = ev.Error;
                            this.BeginInvoke(new Action(() => this.Close()));
                            return;
                        }

                        this.BeginInvoke(new Action(() =>
                        {
                            statusLabel.Text = "Распаковка компонентов...";
                            percentLabel.Text = "Пожалуйста, подождите...";
                            progressBar.Style = ProgressBarStyle.Marquee;
                        }));

                        Thread extractThread = new Thread(() =>
                        {
                            try
                            {
                                string tempExtract = extractDir + "_temp";
                                if (Directory.Exists(tempExtract))
                                    Directory.Delete(tempExtract, true);

                                ZipFile.ExtractToDirectory(zipPath, tempExtract);

                                string[] subDirs = Directory.GetDirectories(tempExtract);
                                string sourceDir = (subDirs.Length == 1) ? subDirs[0] : tempExtract;

                                if (Directory.Exists(extractDir))
                                    Directory.Delete(extractDir, true);

                                Directory.Move(sourceDir, extractDir);

                                if (Directory.Exists(tempExtract))
                                    Directory.Delete(tempExtract, true);

                                if (File.Exists(zipPath))
                                    File.Delete(zipPath);

                                downloadCompleted = true;
                            }
                            catch (Exception ex)
                            {
                                downloadError = ex;
                            }

                            this.BeginInvoke(new Action(() => this.Close()));
                        });
                        extractThread.IsBackground = true;
                        extractThread.Start();
                    };

                    client.DownloadFileAsync(new Uri(downloadUrl), zipPath);
                }
            }
            catch (Exception ex)
            {
                downloadError = ex;
                this.BeginInvoke(new Action(() => this.Close()));
            }
        }

        public bool IsSuccess()
        {
            return downloadCompleted && downloadError == null;
        }

        public Exception GetError()
        {
            return downloadError;
        }
    }

    static class Program
    {
        private const string JRE_DOWNLOAD_URL = "https://cdn.azul.com/zulu/bin/zulu21.52.15-ca-fx-jre21.0.12-win_x64.zip";

        [STAThread]
        static void Main(string[] args)
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);

            try
            {
                string appDataDir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "gravitlauncher");
                Directory.CreateDirectory(appDataDir);

                string targetJar = Path.Combine(appDataDir, "Launcher.jar");
                ExtractEmbeddedJar(targetJar);

                string javawExe = FindJavaExecutable(appDataDir);
                if (string.IsNullOrEmpty(javawExe) || !File.Exists(javawExe))
                {
                    string zipFile = Path.Combine(appDataDir, "zulu-fx-jre21.zip");
                    string runtimeDir = Path.Combine(appDataDir, "runtime");

                    DownloaderForm form = new DownloaderForm(JRE_DOWNLOAD_URL, zipFile, runtimeDir);
                    Application.Run(form);

                    if (!form.IsSuccess())
                    {
                        string msg = form.GetError() != null ? form.GetError().Message : "Загрузка была прервана.";
                        MessageBox.Show("Не удалось загрузить компоненты Java 21:\n" + msg, "Ошибка GravitLauncher", MessageBoxButtons.OK, MessageBoxIcon.Error);
                        return;
                    }

                    javawExe = FindJavaExecutable(appDataDir);
                }

                if (string.IsNullOrEmpty(javawExe) || !File.Exists(javawExe))
                {
                    MessageBox.Show("Исполняемый файл javaw.exe не найден.", "Ошибка GravitLauncher", MessageBoxButtons.OK, MessageBoxIcon.Error);
                    return;
                }

                ProcessStartInfo psi = new ProcessStartInfo();
                psi.FileName = javawExe;
                psi.WorkingDirectory = appDataDir;
                psi.UseShellExecute = false;
                psi.CreateNoWindow = true;

                string jvmArgs = "-Dfile.encoding=UTF-8 -jar \"" + targetJar + "\"";
                if (args.Length > 0)
                {
                    jvmArgs += " " + string.Join(" ", args);
                }
                psi.Arguments = jvmArgs;

                Process.Start(psi);
            }
            catch (Exception ex)
            {
                MessageBox.Show("Ошибка запуска GravitLauncher:\n" + ex.Message, "GravitLauncher", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        private static void ExtractEmbeddedJar(string targetPath)
        {
            Assembly asm = Assembly.GetExecutingAssembly();
            Stream resStream = null;

            foreach (string name in asm.GetManifestResourceNames())
            {
                if (name.EndsWith("Launcher.jar", StringComparison.OrdinalIgnoreCase))
                {
                    resStream = asm.GetManifestResourceStream(name);
                    break;
                }
            }

            if (resStream == null)
            {
                string localJar = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Launcher.jar");
                if (File.Exists(localJar))
                {
                    File.Copy(localJar, targetPath, true);
                    return;
                }
                if (!File.Exists(targetPath))
                {
                    throw new FileNotFoundException("Встроенный файл Launcher.jar не найден в исполняемом файле.");
                }
                return;
            }

            using (resStream)
            using (FileStream fs = new FileStream(targetPath, FileMode.Create, FileAccess.Write, FileShare.None))
            {
                byte[] buffer = new byte[81920];
                int read;
                while ((read = resStream.Read(buffer, 0, buffer.Length)) > 0)
                {
                    fs.Write(buffer, 0, read);
                }
            }
        }

        private static string FindJavaExecutable(string appDataDir)
        {
            string p1 = Path.Combine(appDataDir, "runtime", "bin", "javaw.exe");
            if (File.Exists(p1)) return p1;

            string baseDir = AppDomain.CurrentDomain.BaseDirectory;
            string p2 = Path.Combine(baseDir, ".jdk", "bin", "javaw.exe");
            if (File.Exists(p2)) return p2;

            string guardDir = Path.Combine(appDataDir, "guard");
            if (Directory.Exists(guardDir))
            {
                string[] files = Directory.GetFiles(guardDir, "javaw.exe", SearchOption.AllDirectories);
                if (files.Length > 0) return files[0];
            }

            string javaHome = Environment.GetEnvironmentVariable("JAVA_HOME");
            if (!string.IsNullOrEmpty(javaHome))
            {
                string p3 = Path.Combine(javaHome, "bin", "javaw.exe");
                if (File.Exists(p3)) return p3;
            }

            return null;
        }
    }
}
