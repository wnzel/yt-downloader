<p align="center"><img src="assets/icon.png" width="128" alt=""></p>

<h1 align="center">YT Downloader for Mac</h1>

<p align="center">Paste a YouTube link, pick <b>MP3</b>, <b>WAV</b> or <b>MP4</b>, done.</p>

---

## Install (one time, about 2 minutes)

1. Open **Terminal**: press <kbd>⌘ Cmd</kbd> + <kbd>Space</kbd>, type `Terminal`, press <kbd>Return</kbd>.
2. Copy the line below (click the copy icon on its right), paste it into Terminal with <kbd>⌘ Cmd</kbd> + <kbd>V</kbd>, and press <kbd>Return</kbd>:

```bash
curl -fsSL https://raw.githubusercontent.com/wnzel/yt-downloader/main/install.sh | bash
```

3. Wait until you see **✓ All done!**
   If your Mac asks to let Terminal use your **Downloads** folder, click **Allow**.

YT Downloader opens by itself and gets added to your **Dock**. You can close the install window.

> No password needed. Nothing else gets installed on your Mac.

## How to use it

1. Click **YT Downloader** in your Dock. A window opens.
2. Copy a YouTube link, click in the window, paste it (<kbd>⌘ Cmd</kbd> + <kbd>V</kbd>) and press <kbd>Return</kbd>.
3. Type a number and press <kbd>Return</kbd>:

   | Type | You get |
   |:---:|---|
   | **1** | **MP3**: audio, for music and podcasts |
   | **2** | **WAV**: audio at full quality (bigger files) |
   | **3** | **MP4**: video |

4. Your file is saved in **Downloads › YT Downloader**.
5. Paste another link to keep going.

Other keys (type the letter, then press <kbd>Return</kbd>):

| Key | What it does |
|:---:|---|
| **u** | Update (do this if downloads stop working) |
| **o** | Open your downloads folder |
| **q** | Quit |

Tip: if you already copied a link, you can just press <kbd>Return</kbd> and it uses that link.

## Something stopped working?

YouTube changes things often, so the downloader needs updates now and then.
It checks once a week by itself, but you can do it right away:

1. Type **u** and press <kbd>Return</kbd>.
2. Try your link again.

Still broken? Run the install line again. It reinstalls everything fresh and keeps your downloads.

## Uninstall

Type **uninstall** in the YT Downloader window, or paste this into Terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/wnzel/yt-downloader/main/uninstall.sh | bash
```

Your downloaded files stay in **Downloads › YT Downloader**.

---

<details>
<summary><b>What's inside (for the curious)</b></summary>

The installer downloads three free tools into `~/Library/Application Support/YT Downloader/`:

- [yt-dlp](https://github.com/yt-dlp/yt-dlp): the downloader
- [ffmpeg](https://ffmpeg.martin-riedl.de/): converts to MP3, WAV and MP4
- [Deno](https://github.com/denoland/deno): yt-dlp needs it to read YouTube pages

It also makes a small **YT Downloader** app in Applications that opens the menu in Terminal.

Format details:

- **MP3**: best-quality VBR (V0), with title and cover art.
- **WAV**: uncompressed audio.
- **MP4**: H.264 video + AAC audio so it plays everywhere on Apple devices (QuickTime, Photos, iMovie, iPhone).

A link to a video inside a playlist downloads just that one video.
</details>

Please only download videos you have the right to.
