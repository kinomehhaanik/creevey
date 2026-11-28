# Phoenix Slides (fork with video, GPS and Esc-to-quit)

This is a personal fork of [Phoenix Slides](https://github.com/gobbledegook/creevey)
by Dominic Yu. It adds a few IrfanView-style conveniences. Everything else is
the upstream app as of version 1.6.2; the original README follows below.

## What this fork adds

**Video files.** Movie files that macOS's AVFoundation can play (mov, mp4, m4v,
3gp, …) are listed together with the images.

- In the browser, a video's thumbnail is a frame from the video with a ▶ badge.
- In the slideshow, the video starts playing immediately, with floating player
  controls (similar to Quick Look, but full screen).
- Arrow keys still move to the previous/next file; space plays/pauses the video.
- With auto-advance on, the slideshow waits until the video has finished.
- The info panel (`i`) shows duration, codec, frame rate, audio yes/no,
  creation date and location instead of EXIF tags.
- Some formats AVFoundation lists (e.g. avi, mpg, vob) may not actually play,
  depending on the codec inside the file.

**`m`: show location in Google Maps.** In the slideshow, `m` opens the GPS
location of the current file in Google Maps in your web browser. It reads
EXIF GPS tags from images and ISO 6709 location metadata from videos (the
QuickTime location tags that phones commonly write). If the file has no
location, the app beeps and says so.

**Esc quits in full screen.** In a full-screen slideshow, Esc ends the
slideshow *and* quits the app, like IrfanView. `q` still ends the slideshow and
returns to the browser window, and Esc in a windowed slideshow behaves as
before.

**Smaller changes**

- Movies are registered as a "Viewer" document type, so the app can be chosen
  in Finder's *Open With* for videos.
- "Automatically check for updates" is off by default, so an upstream update
  doesn't replace the fork. (It can be turned back on in Preferences.)
- The keyboard cheat sheet (`h`) lists the new keys (English only).

The new code is mostly in `DYVideoSupport.h/.m`; the hooks are in
`SlideshowWindow.m`, `DYImageCache.m` and `CreeveyController.m`.

## Building the fork

Requires Xcode. Without an Apple developer account, sign the app ad hoc:

```bash
xcodebuild -project creevey.xcodeproj -scheme "Phoenix Slides" -configuration Release \
  -derivedDataPath build CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= CODE_SIGN_STYLE=Manual build
```

The app ends up in `build/Build/Products/Release/Phoenix Slides.app`. Copy it
to `/Applications` (quit Phoenix Slides first). The fork uses the same bundle
identifier as the original, so it replaces it and keeps its preferences; if the
original was installed with Homebrew, uninstall that cask first so
`brew upgrade` doesn't overwrite the fork.

## License

Same as upstream: Creative Commons Attribution-NonCommercial-ShareAlike 2.0
(see the header of each source file). Original work © Dominic Yu.

---

# Phoenix Slides (original README)

Official web site: <https://blyt.net/phxslides/>

Phoenix Slides aims to be the fastest way to browse and view the image files
on your disk. Features include the following:

- Fast thumbnailing. Uses embedded EXIF (for jpeg and heic) or JPEG (for raw) previews when appropriate. Otherwise uses macOS's Image I/O framework to scale down images quickly.
- Slideshows (full screen or in a window) with random, loop, and/or auto-advance options
- Special support for sorting files by EXIF (creation) date
- Support for animated GIF and WebP files
- Support for viewing EXIF metadata

And of course, it is open source! After a major code overhaul the source should be
fairly readable now. It's not Swift (this app was started in 2005 when macOS was
called OS X 10.3 and the system frameworks still had very basic bugs in them),
but it's modern!

Enjoy!

## Localization

If anyone wants to help translate to any currently supported or new languages,
let me know. Lately I've been just plugging new strings into google translate
and massaging those results. (I don't actually speak Italian!)

## Compiling

The master branch will generally require the latest version of Xcode.

Commit 7d0cc7e should compile for 10.6+. https://github.com/gobbledegook/creevey/releases/tag/v1.3.1i

Branch xcode326 will compile a universal binary with PPC support but requires Xcode 3.2.6. https://github.com/gobbledegook/creevey/tree/xcode326

## Etymology

`creevey` was the code name for Phoenix Slides when I first started developing it
and code names were cool.
Colin Creevey is the kid in Harry Potter who keeps taking pictures.
