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

namespace ServerCandyLauncher
{
    static class Program
    {
        [STAThread]
        static void Main(string[] args)
        {
            try
            {
                Application.EnableVisualStyles();
                Application.SetCompatibleTextRenderingDefault(false);

                // Enable TLS 1.2 (3072) and TLS 1.3 (12288) on .NET Framework 4.x
                ServicePointManager.SecurityProtocol = (SecurityProtocolType)3072 | (SecurityProtocolType)12288 | SecurityProtocolType.Tls12;

                string appData = Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData);
                string projectDir = Path.Combine(appData, "ServerCandy");
                Directory.CreateDirectory(projectDir);

                string targetJar = Path.Combine(projectDir, "Launcher.jar");

                var assembly = Assembly.GetExecutingAssembly();
                string resourceName = "ServerCandy.Launcher.jar";

                using (Stream stream = assembly.GetManifestResourceStream(resourceName))
                {
                    if (stream != null)
                    {
                        using (FileStream fs = new FileStream(targetJar, FileMode.Create, FileAccess.Write, FileShare.None))
                        {
                            stream.CopyTo(fs);
                        }
                    }
                }

                string javaPath = FindJavaFXExecutable(projectDir);
                if (string.IsNullOrEmpty(javaPath) || !File.Exists(javaPath))
                {
                    string jreDir = Path.Combine(projectDir, "jre");
                    try
                    {
                        if (Directory.Exists(jreDir)) Directory.Delete(jreDir, true);
                    }
                    catch { }

                    bool ok = DownloadAndInstallJava(projectDir);
                    if (!ok)
                    {
                        MessageBox.Show("Не удалось загрузить компоненты JavaFX 21. Пожалуйста, проверьте подключение к интернету.", "ServerCandy Launcher", MessageBoxButtons.OK, MessageBoxIcon.Error);
                        return;
                    }
                    javaPath = FindJavaFXExecutable(projectDir);
                }

                if (string.IsNullOrEmpty(javaPath) || !File.Exists(javaPath))
                {
                    MessageBox.Show("Не удалось найти исполняемый файл Java 21 с поддержкой JavaFX.", "ServerCandy Launcher", MessageBoxButtons.OK, MessageBoxIcon.Error);
                    return;
                }

                string binDir = Path.GetDirectoryName(javaPath);
                string jreRoot = Path.GetDirectoryName(binDir);
                string jmodsDir = Path.Combine(jreRoot, "jmods");

                string jvmArgs;
                if (Directory.Exists(jmodsDir))
                {
                    jvmArgs = string.Format("--module-path \"{0}\" --add-modules ALL-MODULE-PATH,javafx.controls,javafx.fxml,javafx.graphics,javafx.base,javafx.media --add-opens java.base/java.lang=ALL-UNNAMED --add-opens java.desktop/sun.awt=ALL-UNNAMED --add-opens java.desktop/sun.font=ALL-UNNAMED -Dfile.encoding=UTF-8 -jar \"{1}\"", jmodsDir, targetJar);
                }
                else
                {
                    jvmArgs = string.Format("--add-opens java.base/java.lang=ALL-UNNAMED --add-opens java.desktop/sun.awt=ALL-UNNAMED --add-opens java.desktop/sun.font=ALL-UNNAMED -Dfile.encoding=UTF-8 -jar \"{0}\"", targetJar);
                }

                ProcessStartInfo psi = new ProcessStartInfo();
                psi.FileName = javaPath;
                psi.Arguments = jvmArgs;
                psi.WorkingDirectory = projectDir;
                psi.UseShellExecute = false;
                psi.CreateNoWindow = true;

                Process.Start(psi);
            }
            catch (Exception ex)
            {
                MessageBox.Show("Ошибка запуска лаунчера:\n" + ex.Message, "ServerCandy Launcher", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        static bool HasJavaFXSupport(string javawPath)
        {
            try
            {
                if (string.IsNullOrEmpty(javawPath) || !File.Exists(javawPath)) return false;

                string binDir = Path.GetDirectoryName(javawPath);
                string jreRoot = Path.GetDirectoryName(binDir);

                string jmodsDir = Path.Combine(jreRoot, "jmods");
                if (Directory.Exists(jmodsDir))
                {
                    if (File.Exists(Path.Combine(jmodsDir, "javafx.controls.jmod")) ||
                        File.Exists(Path.Combine(jmodsDir, "javafx.fxml.jmod")))
                        return true;
                }

                string libDir = Path.Combine(jreRoot, "lib");
                if (Directory.Exists(libDir))
                {
                    if (File.Exists(Path.Combine(libDir, "javafx.properties")) ||
                        File.Exists(Path.Combine(libDir, "javafx-controls.jar")))
                        return true;
                }

                string releaseFile = Path.Combine(jreRoot, "release");
                if (File.Exists(releaseFile))
                {
                    string txt = File.ReadAllText(releaseFile);
                    if (txt.IndexOf("javafx", StringComparison.OrdinalIgnoreCase) >= 0 ||
                        txt.IndexOf("LibericaJDK-Full", StringComparison.OrdinalIgnoreCase) >= 0 ||
                        txt.IndexOf("FX", StringComparison.OrdinalIgnoreCase) >= 0)
                        return true;
                }
            }
            catch { }

            return false;
        }

        static string FindJavaFXExecutable(string projectDir)
        {
            string privateJre = Path.Combine(projectDir, "jre", "bin", "javaw.exe");
            if (File.Exists(privateJre) && HasJavaFXSupport(privateJre))
            {
                return privateJre;
            }

            string javaHome = Environment.GetEnvironmentVariable("JAVA_HOME");
            if (!string.IsNullOrEmpty(javaHome))
            {
                string p = Path.Combine(javaHome, "bin", "javaw.exe");
                if (File.Exists(p) && HasJavaFXSupport(p)) return p;
            }

            string[] searchRoots = new string[] {
                Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles),
                Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86)
            };

            foreach (string root in searchRoots)
            {
                if (string.IsNullOrEmpty(root) || !Directory.Exists(root)) continue;

                string[] vendorDirs = new string[] { "BellSoft", "Zulu" };
                foreach (string vendor in vendorDirs)
                {
                    string vpath = Path.Combine(root, vendor);
                    if (Directory.Exists(vpath))
                    {
                        foreach (string sub in Directory.GetDirectories(vpath))
                        {
                            string javaw = Path.Combine(sub, "bin", "javaw.exe");
                            if (File.Exists(javaw) && HasJavaFXSupport(javaw)) return javaw;
                        }
                    }
                }
            }

            return null;
        }

        static bool DownloadAndInstallJava(string projectDir)
        {
            string jreDir = Path.Combine(projectDir, "jre");
            string tempZip = Path.Combine(Path.GetTempPath(), "servercandy_jdk21_full.zip");

            string[] downloadUrls = new string[] {
                "https://download.bell-sw.com/java/21.0.6+10/bellsoft-jdk21.0.6+10-windows-amd64-full.zip",
                "https://download.bell-sw.com/java/21.0.5+11/bellsoft-jdk21.0.5+11-windows-amd64-full.zip"
            };

            using (DownloadProgressForm form = new DownloadProgressForm(downloadUrls, tempZip))
            {
                DialogResult dr = form.ShowDialog();
                if (dr != DialogResult.OK || !File.Exists(tempZip))
                {
                    return false;
                }
            }

            try
            {
                string extractTemp = Path.Combine(Path.GetTempPath(), "servercandy_jdk_unpacked_" + Guid.NewGuid().ToString("N"));
                if (Directory.Exists(extractTemp)) Directory.Delete(extractTemp, true);
                Directory.CreateDirectory(extractTemp);

                ZipFile.ExtractToDirectory(tempZip, extractTemp);

                string foundRoot = null;
                if (File.Exists(Path.Combine(extractTemp, "bin", "javaw.exe")))
                {
                    foundRoot = extractTemp;
                }
                else
                {
                    foreach (string sub in Directory.GetDirectories(extractTemp))
                    {
                        if (File.Exists(Path.Combine(sub, "bin", "javaw.exe")))
                        {
                            foundRoot = sub;
                            break;
                        }
                    }
                }

                if (foundRoot != null)
                {
                    if (Directory.Exists(jreDir)) Directory.Delete(jreDir, true);
                    Directory.CreateDirectory(jreDir);

                    CopyDirectory(foundRoot, jreDir);
                }

                try { File.Delete(tempZip); } catch { }
                try { Directory.Delete(extractTemp, true); } catch { }

                string privateJavaw = Path.Combine(jreDir, "bin", "javaw.exe");
                return File.Exists(privateJavaw) && HasJavaFXSupport(privateJavaw);
            }
            catch (Exception ex)
            {
                MessageBox.Show("Ошибка распаковки Java 21 Full:\n" + ex.Message, "ServerCandy Launcher", MessageBoxButtons.OK, MessageBoxIcon.Error);
                return false;
            }
        }

        static void CopyDirectory(string sourceDir, string targetDir)
        {
            foreach (string dirPath in Directory.GetDirectories(sourceDir, "*", SearchOption.AllDirectories))
            {
                Directory.CreateDirectory(dirPath.Replace(sourceDir, targetDir));
            }
            foreach (string newPath in Directory.GetFiles(sourceDir, "*.*", SearchOption.AllDirectories))
            {
                File.Copy(newPath, newPath.Replace(sourceDir, targetDir), true);
            }
        }
    }

    public class DownloadProgressForm : Form
    {
        private ProgressBar progressBar;
        private Label lblStatus;
        private string[] urls;
        private string targetPath;
        private WebClient client;

        public DownloadProgressForm(string[] urls, string targetPath)
        {
            this.urls = urls;
            this.targetPath = targetPath;

            this.Text = "ServerCandy Launcher - Загрузка компонентов";
            this.Size = new Size(460, 160);
            this.FormBorderStyle = FormBorderStyle.FixedDialog;
            this.StartPosition = FormStartPosition.CenterScreen;
            this.MaximizeBox = false;
            this.MinimizeBox = false;
            this.BackColor = Color.FromArgb(24, 24, 28);
            this.ForeColor = Color.White;

            lblStatus = new Label();
            lblStatus.Text = "Загрузка компонентов JavaFX (BellSoft Liberica Full 21)...";
            lblStatus.Location = new Point(20, 20);
            lblStatus.Size = new Size(400, 30);
            lblStatus.Font = new Font("Segoe UI", 9.5f, FontStyle.Regular);
            this.Controls.Add(lblStatus);

            progressBar = new ProgressBar();
            progressBar.Location = new Point(20, 60);
            progressBar.Size = new Size(400, 26);
            progressBar.Style = ProgressBarStyle.Continuous;
            this.Controls.Add(progressBar);

            this.Shown += (s, e) => StartDownload(0);
        }

        private void StartDownload(int urlIndex)
        {
            if (urlIndex >= urls.Length)
            {
                this.DialogResult = DialogResult.Abort;
                this.Close();
                return;
            }

            lblStatus.Text = "Загрузка Java 21 Full (JavaFX)...";
            progressBar.Value = 0;

            client = new WebClient();
            client.Headers.Add("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) ServerCandyLauncher");
            client.DownloadProgressChanged += (s, e) =>
            {
                progressBar.Value = Math.Min(100, Math.Max(0, e.ProgressPercentage));
                lblStatus.Text = string.Format("Загрузка Java 21 Full: {0}% ({1:0.0} МБ / {2:0.0} МБ)",
                    e.ProgressPercentage,
                    e.BytesReceived / 1048576.0,
                    e.TotalBytesToReceive / 1048576.0);
            };

            client.DownloadFileCompleted += (s, e) =>
            {
                if (e.Error != null || e.Cancelled)
                {
                    StartDownload(urlIndex + 1);
                }
                else
                {
                    lblStatus.Text = "Распаковка и установка компонентов...";
                    this.DialogResult = DialogResult.OK;
                    this.Close();
                }
            };

            try
            {
                client.DownloadFileAsync(new Uri(urls[urlIndex]), targetPath);
            }
            catch
            {
                StartDownload(urlIndex + 1);
            }
        }

        protected override void OnFormClosing(FormClosingEventArgs e)
        {
            if (client != null && client.IsBusy)
            {
                client.CancelAsync();
            }
            base.OnFormClosing(e);
        }
    }
}
