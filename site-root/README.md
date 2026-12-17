# benjaminrenard19.github.io

The root of the GitHub Pages domain. It exists for one reason: iOS only reads
`/.well-known/apple-app-site-association` at the root of a domain, and that file
tells iPhones that `/paris-cinema/f.html` (friend links) and `/paris-cinema/t.html` (tournament
invites) belong to Sloth Cinema,
so those links open the app directly (AirDrop, Messages…) instead of Safari.

Set up once: create a public GitHub repository named `benjaminrenard19.github.io`,
put these files at its root (including the hidden `.well-known` folder and
`.nojekyll`, without which GitHub Pages skips dot-folders), and turn on Pages
(Settings › Pages › Deploy from a branch › main / root).

`index.html` just sends visitors to the Sloth Cinema site.
