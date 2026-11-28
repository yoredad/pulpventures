evade game

layout
full screen overlay 1080x2400 split into two 1080x1200 areas
black background

upper area: 1080x1200
villain portrait in top area 1080x1100 at the top of the upper area with left corner at 0,0
message area beneath the villain portrait 1080x100px

lower area: 1080x1200
black background
play mat is 1080x1100 5 columns 200px wide with 40px space on the left and right side. aligned at the top of the lower section
columns are split into 3 rows: flashlight 200px light beam 700px player icon 200px
button/score row at the bottom of the lower section 1080x100 px 
each column split 

initially there are no flashlights at the top of the columns
only the player icon is shown. plus the left and right buttons and zero for the score.  the score needs no label just the number
display a random villain line in the top message area and wait 3 seconds then start the first round of the match

match flow:
flashlights appear at the top of the play mat
there 5 columns
4 have flashlights pointing down
1 hero icon starts a match in the middle column
0.5 seconds after appearing, the flashlights flash a beam the full height of the column
if the player icon is in one of the flashlight columns when this triggers he gains no points for that round
if the player icon is in the safe column where there is no flashlight then he gains 1 point
the flashlights turn off and hide.  randomly shuffle the flashlight positions.  show the flashlights in their new positions and start the 0.5 timer
20 rounds are played
a running count of successful points is kept and displayed in the bottom row of the lower area centered
after 20 rounds the match ends
the number of successes is the value of a d20 roll
a raw score of 0 or 1 is automatic fail.  a raw score of 20 is automatic success
modifiers for hero stats agility and luck are applied to the score
the total is compared to the villain raw agility stat
if the value is >= to the villain raw agility stat the player wins, otherwise the villain wins
player navigation is handled by clicking left and right buttons. the player icon moves to 1 column to the right or left depending on the button clicked
tapping the column next to the column that currently contains  the player icon also navigates the player icon 1 column in that direction. the entire column is a valid touch target.
position the left button at the left edge of the  screen and the right button at the right edge of the screen
display numeric count in the center between the buttons that displays the current success count
if the player wins display a success taunt in the upper message area. send an evade notifcation with "hero wins".  wait 3 seconds and close the overlay
if the villain wins display a fail taunt in the upper message area.  send an evade notification witht "villain wins".  wait 3 seconds and close the overlay


todo:
need flashlight, player silouet and light beam icons
need villain lines, success and fail phrases