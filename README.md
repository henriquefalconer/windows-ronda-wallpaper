# windows-ronda-wallpaper

Sets the **Ronda, Spain** picture from [windows10spotlight.com](https://windows10spotlight.com/images/1889) as the Windows desktop wallpaper.

![Ronda wallpaper](https://windows10spotlight.com/wp-content/uploads/2017/04/3ed2b2b361c4d1916e9f3473ade19641.jpg)

The picture is downloaded on every run (never committed — see `.gitignore`). It is scaled to **fill** the screen, then cropped so that a fixed **10 px margin from the picture's right edge** is removed and that exact point is pinned to the screen's right edge — for any resolution / aspect ratio.

## Run

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/henriquefalconer/windows-ronda-wallpaper/main/set-wallpaper.ps1 | iex"
```

`set-ronda-wallpaper.bat` is just that same one-liner if you prefer a double-click.
