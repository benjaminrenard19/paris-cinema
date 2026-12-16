#!/bin/zsh
# Renders the App Store images with headless Chrome into docs/appstore/out:
#   header-3840x1646.png, header-5244x2950.png   (Product page › Header)
#   search-3840x2560.png                         (Product page › Search Results)
#   01-…png to 10-…png, 1206 × 2622              (iPhone 6.3" screenshots)
# The screenshots frame the real app screens in raw/ (simulator, status bar at 9:41).
#   zsh docs/appstore/render.sh
set -e
cd "${0:A:h}"
mkdir -p out
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

shot() { # shot <file> <width> <height> <url fragment>
  "$CHROME" --headless --hide-scrollbars --allow-file-access-from-files --virtual-time-budget=3000 \
    --window-size=$2,$3 --screenshot="$PWD/out/$1" "file://$PWD/$4" >/dev/null 2>&1
  echo "out/$1"
}

shot header-3840x1646.png 3840 1646 "header.html#3840x1646"
shot header-5244x2950.png 5244 2950 "header.html#5244x2950"
shot search-3840x2560.png 3840 2560 "header.html#3840x2560"

i=0
while IFS='|' read -r raw title sub; do
  i=$((i + 1))
  shot "screenshot-$(printf %02d $i).png" 1206 2622 "screenshot.html#$(python3 -c 'import sys,urllib.parse;print(urllib.parse.quote(sys.argv[1]))' "$raw|$title|$sub")"
done <<'LIST'
00-stage|Christmas<br>at the cinema|Every new release in Paris, week by week
03-plan|Plan your week<br>in one tap|One film, a double or a triple
02-film|Ratings and<br>session times|Critics, audience and 100+ Paris cinemas
04-otw|Your One<br>To Watch|The films you want, with when and where
10-invite|Invite your<br>friends|Send a festive ticket for your session
09-advent|An advent<br>calendar|A door to open every day until Christmas
07-recap|Your month,<br>as a story|Share your cinema recap, snow included
08-numbers|Every film<br>counts|Films, hours in the dark, your average rating
06-cinemas|Every cinema<br>on the map|Find the ones near you, make them yours
05-hall|Your Hall<br>of Fame|Your best films of the year on the podium
LIST
