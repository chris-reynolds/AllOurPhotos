#All Our Photos

This is supposed to be a trivial little exercise in dart.

It is to provide a webserver on an old desktop at home so we can upload
all out photos from different devices, sync with google photos, caption, rank and orient them.
Also provide support for scanning old photos and doing bulk captions and locations.
Also create albums that can be printed,uploaded to FB or synced with Google Photos

#back-end beginning to stablize. 

## Frank's videos (public, no login)

A deliberate backdoor, added December 2026, so that our cousins can watch and
download Frank Roberts' family films without an All Our Photos account.

**Anyone who knows the address can see these films.** There is no password. The
page asks search engines not to list it, but that is only a request, and the
film addresses are simple numbers that are easy to guess.

### The parts

| Part | Where |
|---|---|
| Page, at `/franks-videos.html` on the server | `all_our_photos_app/web/franks-videos.html` |
| Route `GET /franks-videos/NNN.mp4` and `NNN.jpg` | `franks_film` in `pyserver/src/aopservermain.py` |
| Tests | `pyserver/src/test/test_franks_videos.py` |
| Films, in the server's photo folder | `2026-04/NNN - Title.mp4` |
| Pictures | `2026-04/thumbnails/NNN - Title.jpg` |

`NNN` is exactly three digits, followed by a space, a hyphen and a space. The
films are served from where they are; nothing is copied.

### What it exposes

Only files named as above, in that one month. That includes files added later:
**any `NNN - ...mp4` put in `2026-04`, or `NNN - ...jpg` put in its
`thumbnails`, becomes public** whether or not the page lists it.

### Changing it

- It goes live with the normal deploy (`rdDeployAop`).
- Renaming or moving the films breaks the page.
- To add a film, put the `.mp4` and its `.jpg` in place, add a line to the
  `FILMS` list in the page (the position in the list is the film number), and
  deploy.
- **To close the backdoor**, delete the `franks_film` route and its two
  settings, the page and the tests, then deploy. Browsers and caches may keep a
  film they have already fetched for up to a day.
