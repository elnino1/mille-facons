# Hand images

The hand images in this folder (`hand_left_thumb_{1..5}.png`,
`hand_right_thumb_{1..5}.png`) were extracted from the poster
"affiche 1-10 mains et chiffre" downloaded from
https://bonnesnotes.jejoueenclasse.fr/ (blog "Les (bonnes) notes de JR").

- No licence is stated on the site.
- They are used here at the owner's request, for personal use only.
- Permission MUST be requested from the author before any public release of
  the app (App Store, TestFlight to others, public repository...).

Processing: white background made transparent (flood fill from the borders),
open wrist closed, edges de-haloed, all images of a hand family cropped to a
common canvas (wrist aligned at the bottom) and upscaled x2.

`left` = thumb on the left side of the image, `right` = thumb on the right
side. The number is the count of raised fingers. There is no image for 0
(closed fist): the app shows an empty dashed slot instead.
