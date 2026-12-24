# Changelog

## 1.3.9

- From macOS 27.3 on, macOS no longer asks whether an app may use Accessibility, so anyone new to PrettyFolder there went without **Set as Icon** and the buttons on folders. **Allow Access to Finder** now opens the right place in System Settings and keeps the steps beside it until it is done. Finder is the only app PrettyFolder has to be allowed to look into.
- PrettyFolder could miss that it had just been allowed to use Accessibility, and went on asking for it until it was opened again: macOS tells apps about the change before the user has confirmed it with Touch ID, and gives an app that asks just then the old answer from then on.
- After an update, System Settings could go on showing PrettyFolder as allowed while macOS kept the new version out, and **Allow Accessibility** did nothing. It now takes the old entry off the list first, so that macOS asks again.
- A USB stick or another slow disk could refuse to be ejected soon after it was connected, because PrettyFolder was going through it for copies of folders. It now lets go of a disk the moment it is ejected.
- Opening PrettyFolder now always shows its window. When it wasn't running it only started, and with the menu bar icon turned off nothing showed at all.
- Opened straight from Downloads the first time, PrettyFolder set itself to open at login from the temporary place macOS runs such an app from. That now waits until it is opened from Applications, and it asks to be moved there before anything is turned on.
- PrettyFolder doesn't follow the pointer while its own menu is open, which could make the menu lag on macOS 27.3.
- ⌘Q pressed twice no longer cuts off a picture that is being written.
- Built from source, `make install` no longer leaves the built copy known to macOS, which could then take the Finder menu from it instead of the installed one.

## 1.3.8

- PrettyFolder now tells you when there's a newer version: a dot on its menu bar icon, and **Download PrettyFolder** in its menu and next to the version behind the gear, which open the release page. Once a day it asks GitHub for the number of the newest version, and nothing about you or your folders is sent. **Check for Updates** behind the gear turns that off. It doesn't update itself: download the new version and replace the old one, as the first time.

## 1.3.7

- Each time PrettyFolder started, and each time a disk was connected, it went through everything in your home folder looking for copies of folders, minutes of work for the processor on a Mac with a lot in it. It took macOS saying the Mac's own disk has a "read-only" Spotlight index for Spotlight not being there. Spotlight finds those copies, and PrettyFolder now leaves the rest to it again.

## 1.3.6

- PrettyFolder could still keep the keyboard in rarer cases. It asked macOS about its Accessibility permission when it started, and about Open at Login when the settings opened, and waited for the answers on the thread that also runs its menu; it also read folders' names and icons there, and a network disk that has stopped answering takes as long as it likes. None of that happens on that thread any more, and a window or a panel that comes up after such a wait waits until no menu is open.
- If PrettyFolder stops answering while one of its menus is open, it now quits after 3 seconds rather than 15, so the keyboard is back almost at once. With no menu open nothing else is kept waiting, so it no longer quits then: setting up the picture picker, for one, can take macOS a while.
- **Remove All Pictures** could take off an icon you gave a folder yourself: if PrettyFolder had been stopped in the middle of putting a picture on it, or on a copy made before 1.3.2 that you gave your own icon. It now only takes off icons PrettyFolder drew. Two leftovers from before this update can't be told apart: an icon you gave such a copy before updating is still taken off, and a copy whose original no longer has its picture keeps its own (take it off in PrettyFolder's window).
- On a disk that was all but full, putting a picture on a folder could leave it with no icon at all, sometimes while saying it had worked. The folder now keeps the icon it had, and you are told the disk is full.
- A PrettyFolder opened while another copy is still running (right after an update, say) now waits until that one has quit instead of both looking after the folders at once, which could lose what one of them did. If you keep the old one, the new one gives up after two minutes.
- For a folder on a network disk, the window's title bar no longer shows the folder's icon: macOS reads that from the disk, on the thread that runs PrettyFolder's menus.
- The menu bar menu changes while it is open when macOS says something new, and coming back from System Settings is noticed at once. When macOS doesn't answer for a long time, PrettyFolder hears that it is back within minutes, not hours.
- Quitting during a search stops Spotlight's tools for good, and leaves no files behind.

## 1.3.5

- PrettyFolder could take the keyboard away from every app. Opening its menu in the menu bar asked macOS whether the Finder menu was on, and waited for the answer while the menu, which already had the keyboard, waited to show. Once macOS never answered, and nothing could be typed anywhere for an hour, until PrettyFolder was quit. The menu now opens at once with what PrettyFolder already knows, and such questions to macOS are asked in the background.
- Should PrettyFolder ever stop answering for 15 seconds anyway, it quits, so that it can't keep the keyboard, and leaves a crash report that says where it was stuck.
- Looking for folders no longer waits for Spotlight for good. One night Spotlight stopped answering while the Mac was locked, each disk connected meanwhile left a search waiting for it, and after twelve PrettyFolder couldn't start any more work in the background. Spotlight now gets 10 seconds, a search asked for while the same kind is going on waits for it instead of starting another, and the window waits for one for 15 seconds at most; what turns up later still counts.

## 1.3.4

- **Remove All Pictures** now looks everywhere before it asks: every other disk, however big, and what Spotlight leaves out of your home folder, such as hidden folders and caches. It never stops to ask macOS for access to a folder it hasn't been in. If a big disk takes more than half a minute it asks about what it has found so far, and what turns up later goes the same way.
- It also takes the picture off copies from before folders carried their look, which nothing else could reach any more.
- A copy on a disk Spotlight only gets to after it is connected comes on the list as soon as Spotlight knows about it, however long that takes. So does any new copy while PrettyFolder is running.
- A folder renamed on an exFAT or FAT disk stays known, even when a new folder takes its old name, and an open window stays on it.
- A disk with a whole Mac on it, such as a clone made by a backup app, is left alone by the search, as Time Machine backups are.
- A frame far bigger than the folder no longer draws its edges over the buttons above and below the folder.
- ⌘+ works on keyboard layouts whose Command key only knows the Latin lower row, such as Armenian Phonetic.
- The README shows it all in six short animations.

## 1.3.3

- PrettyFolder now finds copies of folders nobody has opened, folders moved to another disk, and folders moved around an exFAT or FAT disk, by itself: at launch, when a disk is connected, and before a new default look, **Redraw All Pictures** or **Remove All Pictures**. So all of those reach them, and the count in **Remove All Pictures** includes them. A folder in the trash or a backup folder stays out; a clone of a whole disk can't be told from copies, so it counts as copies.
- **Remove All Pictures** and the question about a new default look no longer count folders that were deleted, and no longer say they couldn't reach one.
- **Set as Icon** could fail to come up for a whole drag when the first look at what was being dragged came too early.
- An open window stays on its folder when the folder is moved and a new one takes its old name. It used to switch to the new one.
- A picture no folder uses any more stays beyond its first 90 days as long as all such pictures fit in 500 MB, so a copy on a disk that hasn't been connected for long can still be changed. **Remove All Pictures** still deletes them right away.
- A folder that refuses changes to its attributes is left as it was, with no `Icon` file in it and its picture as it was.
- Putting a new picture on a folder that was moved to another disk and got someone else's icon there no longer leaves its old record on the list.
- The window shows what a folder really shows when PrettyFolder can't change it: someone else's icon, or a picture from another Mac. It used to show a plain folder.

## 1.3.2

- A copy of a folder keeps its picture and stays adjustable after the original changes, gets another picture, loses its picture or is deleted. It used to lose its look if the original changed before the copy was first opened. Each folder now carries its own look, so the same goes for a folder moved to another disk or put back from a backup. A copy that had already lost its look needs its picture chosen again.
- A folder moved elsewhere on its disk stays known even when a new folder, or a copy, takes its old name: a new default look, **Redraw All Pictures** and **Remove All Pictures** still reach it. This needs an APFS or Mac OS Extended disk; on an exFAT or FAT disk a moved folder is found again when it is opened.
- Taking the picture off a renamed or moved folder that wasn't opened first no longer leaves it on the list, where **Remove All Pictures** would report that it can't reach it.
- A folder moved to another disk catches up with a new default look it missed as soon as it is opened in the window.
- A copy opened while the original's disk isn't connected no longer takes the original's place on the list.
- A folder moved into an app or a package isn't written to any more when icons are redrawn.
- A picture no folder uses any more is kept for 90 days, because a copy PrettyFolder hasn't seen yet may still need it. After that the copy keeps showing it, but needs the picture chosen again to change it. **Remove All Pictures** deletes such pictures right away.
- Changing a folder in the window after it was deleted or moved to another disk says that it no longer exists, instead of that it has no picture.

## 1.3.1

- Moving, resizing, pinching and turning a picture in the window are far smoother: a frame took up to 100 ms on the main thread, and now takes 5 to 25 ms.
- ⌘+, ⌘− and the arrow keys work as soon as the window opens, without clicking the folder first.
- Dragging a picture across an empty part of the Desktop no longer puts **Set as Icon** on a folder somewhere else.
- **Set as Icon** no longer fades when the pointer stops just beside it, no longer runs ahead of the pointer in list view, and no longer goes invisible when a new drag starts right after a drop.
- The buttons on a folder stay up, and work, when the folder is partly scrolled out of its window or Finder is busy, and come back right after the trash button without leaving the icon.
- Renaming a folder and making a new one of the old name no longer makes PrettyFolder forget the renamed one. Neither does a disk of the same name, two folders swapping names, or a folder whose permissions were changed.
- One ⌘Z never takes back two changes, and Undo no longer stays on with nothing to undo after closing the window. It keeps working after a folder is renamed in Finder, and no longer moves a folder to a new default look it was meant to be spared.
- Keys right after clicking the Fill or Fit already on are no longer lost.
- With several folders, the trash button or a dropped picture right after a change no longer gives an alert or leaves the new picture turned on some of them.
- A picture for several folders is no longer lost for the rest if the first one's picture changes while it is on its way.
- Folders out of reach when a new default look is saved get it once they can be reached.
- An icon shown over a folder while Finder loads its new one can no longer be left behind on the screen.
- Choosing Quit a second time while PrettyFolder is asking about the default look, or finishing a write, no longer quits on the spot.
- Folders inside an app can't be given a picture through a link to the app either.
- An SVG reached through a link stays sharp at every size.

## 1.3.0

- Turn the picture to any angle with the new dial below the folder: drag it sideways and the picture turns with it, a degree for every few points. It reads the angle as you go, sticks to upright and quarter turns, and ⇧ turns in steps of 15°. Scrolling on it or its arrow keys turn a degree at a time, and a double-click puts the picture upright. The buttons on either side of it turn a quarter turn left or right, and replace the rotate button.

## 1.2.0

- Turn the picture: twist two fingers on the trackpad, drag just outside a corner of its frame, click the new rotate button (⌥-click turns the other way), or press ⌘L or ⌘R. It sticks to upright and to quarter turns, and ⇧ turns it in steps of 15°. With **Fill** a turned picture still covers its whole frame; with **Fit** all of it stays inside.
- The frame can now be made up to eight times as big as the folder, to zoom into part of a picture: pinch, scroll or press ⌘+ well past the folder. A frame bigger than the folder always covers it, so moving it never leaves part of the folder bare. Pictures put on folders from now on are kept at twice the size, so they stay sharp zoomed in.
- Pinching or scrolling a frame that covers the folder zooms around the middle of the folder, so what you look at stays in view.
- The frame in the window is a thin line just outside the picture, with small handles, and shows only while the pointer is over the folder. While you move, resize or turn something, only a faint line is left, so nothing hides the picture's edges.
- A picture taken to the folder's edges now covers the folder right up to its outline at every icon size: no light rim of the folder around it, and no corners of the folder peeking out beside the picture's rounded ones. Folders that already have a picture are redrawn once after the update.
- Dragging the frame's edge up to the folder's top sticks to the folder's own edge instead of to a spot a hair below it, which left a sliver of the folder showing.

## 1.1.0

- One window for everything: the folder's picture, where it sits on the folder, the default look, and the few settings behind the gear. It replaces the Settings, folder look and welcome windows.
- Move and resize the picture's frame right on the folder: drag it to move it, its handles to resize it, and pinch or scroll to make it bigger or smaller, the picture with it. Drag with the right mouse button (or with Control, or double-click and drag) to move the picture inside the frame and pick the part that shows. Everything snaps to the folder's edges and middle; arrow keys nudge the frame and, with ⌥, the picture; ⌘+ and ⌘− make the frame bigger or smaller; ⇧ keeps the proportions, ⌥ resizes around the middle and ⌘ turns snapping off. The folder changes right away, and ⌘Z undoes.
- A picture made bigger than the folder is clipped to the folder's outline instead of covering the space around it.
- A picture across the back and the front of the folder takes on the folder's light and shade, so it shows the same depth as the folder.
- Pointing at a folder brings up buttons to choose a picture, remove it or open the window. They replace the button on the folder's tab.
- Drop a picture on the window to put it on the folder.
- Finder's right-click menu has a single item, **Folder Picture…**, which opens the window.
- Finder shows a folder's new picture or look right away, without flashing the plain folder in between. Before, it often kept showing the old picture.
- A new icon takes the old one's place in a single step. Before, the folder had no picture for a moment each time, and if Finder looked just then, after quick changes say, it could show a plain folder.
- Clicking in Finder right after a change, after **Done** say, no longer shows a plain folder while Finder is still loading the new picture.
- Changing a folder's picture no longer changes its modification date, so it doesn't jump around in windows sorted by date.
- VoiceOver can move and resize the picture's frame, and move the picture inside it.
- **Remove All Pictures** keeps the folders it can't reach right now, on a disk that isn't connected for example, and tells you which, so they can be done later. Before, it forgot them with their pictures still on.
- Folders inside apps and other packages are left alone, like the packages themselves.
- A folder list that couldn't be read keeps only the stored pictures it mentions, so the others are cleaned up as usual.
- Other apps can only open PrettyFolder's window for folders. They can no longer ask it to choose or remove pictures.
- Quitting waits for the last change to be written.
- Turning on the Finder menu from a copy that macOS runs from Downloads or a disk image asks you to move PrettyFolder to Applications first.

## 1.0.1

- Fixed a crash when a picture dragged out of Photos, Safari or Mail was dropped on the **Set as Icon** badge.
- Folders on a disk that isn't connected, or moved to another disk, keep their picture and look. Folders that stay missing are forgotten after 90 days.
- If the folder list can't be read, it is set aside instead of being replaced, and no stored picture is deleted.
- When another app asks PrettyFolder to remove pictures, it asks you first.
- The badge no longer loses a drop when the pointer moves away right after letting go, or while it fades out.
- The tab button reacts to a click, so pressing on a folder's tab to drag the folder no longer opens the picker.
- The drop badge and tab button turn on even when macOS is slow to report the Accessibility permission.

## 1.0.0

First release.
