-- =============================================================================
-- xmonad.hs — xmonad session config (Kiro edition)
--
-- The keys, apps, bar and look follow the other Kiro tiling WMs (ohmychadwm
-- master set, SUPER as the modifier). Super+Shift+R recompiles and restarts.
--
-- Settings come from ~/.config/xmonad/kiro-settings (key = value lines: gap,
-- border width and colours, focus follows the mouse, smart borders, terminal,
-- file manager) and app rules from ~/.config/xmonad/kiro-rules, both read at
-- every start: a settings tool rewrites them and runs `xmonad --restart`, no
-- recompile needed. A missing or broken file or line leaves the defaults below.
--
-- Session apps (tray, compositor, wallpaper, polybar) start from autostart.sh.
-- =============================================================================

import XMonad
import XMonad.Actions.CycleWS
import XMonad.Actions.OnScreen (viewOnScreen)
import XMonad.Actions.PhysicalScreens (PhysicalScreen (..), getScreen, onNextNeighbour, onPrevNeighbour)
import XMonad.Actions.RotSlaves
import XMonad.Actions.WithAll (killAll)
import XMonad.Hooks.EwmhDesktops
import XMonad.Hooks.ManageDocks
import XMonad.Hooks.ManageHelpers
import XMonad.Hooks.SetWMName
import XMonad.Hooks.UrgencyHook
import XMonad.Layout.Grid
import XMonad.Layout.NoBorders
import qualified XMonad.Layout.NoBorders as NB
import XMonad.Layout.ResizableTile
import XMonad.Layout.Spacing
import XMonad.Layout.ToggleLayouts
import XMonad.Util.EZConfig
import XMonad.Util.Run (runProcessWithInput)
import XMonad.Util.SpawnOnce

import qualified XMonad.StackSet as W

import Control.Exception (SomeException, try)
import Control.Monad.Reader (ask)
import Control.Monad (forM_, when)
import Data.Char (isSpace, toLower)
import Data.List (isInfixOf)
import Data.Maybe (fromMaybe)
import System.Exit (exitSuccess)
import Text.Read (readMaybe)
import System.Directory (doesFileExist, getHomeDirectory, removeFile)

import qualified Data.Map as M

-- ── Settings (kiro-settings) ─────────────────────────────────────────────────

data Settings = Settings
  { gap         :: Integer
  , borderW     :: Dimension
  , focusedCol  :: String
  , normalCol   :: String
  , followMouse :: Bool
  , smartB      :: Bool
  , term        :: String
  , fileMgr     :: String
  , homes       :: [Int]
  }

defaults :: Settings
defaults = Settings { gap = 6, borderW = 3, focusedCol = "#5e81ac", normalCol = "#3b4252"
                    , followMouse = True, smartB = False, term = "alacritty", fileMgr = "thunar"
                    , homes = [] }

trim :: String -> String
trim = f . f where f = reverse . dropWhile isSpace

readSettings :: FilePath -> IO Settings
readSettings path = do
  r <- try (readFile path) :: IO (Either SomeException String)
  let pairs = case r of
        Left _  -> []
        Right t -> [ (trim k, trim (drop 1 v))
                   | l <- lines t, let l' = trim l, not (null l'), head l' /= '#'
                   , let (k, v) = break (== '=') l', not (null v) ]
      num k d = fromMaybe d (lookup k pairs >>= readMaybe)
      col k d = case lookup k pairs of
        Just c@('#':_) -> c
        _              -> d
      bool k d = case lookup k pairs of
        Just v | v `elem` ["true", "yes", "on", "1"]  -> True
               | v `elem` ["false", "no", "off", "0"] -> False
        _ -> d
      str k d = case lookup k pairs of
        Just v | not (null v) -> v
        _ -> d
      ints k = case lookup k pairs of
        Just v -> fromMaybe [] (mapM readMaybe (words v))
        _      -> []
  length pairs `seq` return Settings
    { gap        = max 0 (num "gap" (gap defaults))
    , borderW    = num "border_width" (borderW defaults)
    , focusedCol = col "focused_border" (focusedCol defaults)
    , normalCol  = col "normal_border" (normalCol defaults)
    , followMouse = bool "focus_follows_mouse" (followMouse defaults)
    , smartB     = bool "smart_borders" (smartB defaults)
    , term       = str "terminal" (term defaults)
    , fileMgr    = str "file_manager" (fileMgr defaults)
    , homes      = ints "screens"
    }

-- ── App rules (kiro-rules) ───────────────────────────────────────────────────
-- One line per app: `WM_CLASS | workspace | tile, float or centre`, e.g. `firefox | 2 | tile`.
-- An empty workspace keeps the current one; a workspace is shown when the app opens. Written by the App
-- placement page.

data Rule = Rule String String String

readRules :: FilePath -> IO [Rule]
readRules path = do
  r <- try (readFile path) :: IO (Either SomeException String)
  return $ case r of
    Left _  -> []
    Right t -> [ Rule c w m
               | l <- lines t, let l' = trim l, not (null l'), head l' /= '#'
               , [c, w, m] <- [map trim (splitBar l')], not (null c) ]
  where splitBar s = case break (== '|') s of
          (a, [])     -> [a]
          (a, _:rest) -> a : splitBar rest

ruleHook :: [String] -> [Rule] -> ManageHook
ruleHook wss rules = composeAll
  [ classIs c --> (shiftTo w <+> place m) | Rule c w m <- rules ]
  where
    -- move the window there and show that workspace, like the other Kiro TWMs' rules (switchtag / follow)
    shiftTo w | w `elem` wss = doShift w <+> doF (W.greedyView w)
              | otherwise    = idHook
    place m | m == "float"                  = doFloat
            | m `elem` ["centre", "center"] = doCenterFloat
            | m == "tile"                   = ask >>= doF . W.sink
            | otherwise                     = idHook

-- A Belgian (be) keyboard gets the AZERTY number row for the workspace keys.
isBelgian :: IO Bool
isBelgian = do
  r <- try (runProcessWithInput "setxkbmap" ["-query"] "") :: IO (Either SomeException String)
  return $ case r of
    Right out -> any (\l -> "layout:" `isInfixOf` l && "be" `elem` splitComma (drop 7 l)) (lines out)
    Left _    -> False
  where splitComma s = words (map (\c -> if c == ',' then ' ' else c) s)

-- ── Apps ─────────────────────────────────────────────────────────────────────

rofiApps :: String
-- The app menu of the leftwm edition, one menu across the Kiro TWMs, also behind the bar icon.
rofiApps = "rofi -no-config -no-lazy-grab -show drun -modi drun -theme ~/.config/xmonad/rofi/leftwm/launcher2.rasi"

-- ── Layouts ──────────────────────────────────────────────────────────────────
-- Side by side (master left), stacked, grid, monocle; Super+F toggles fullscreen.

myLayout s = toggleLayouts (noBorders Full) $ avoidStruts $ lessBorders borders $ spaced $
  tiled ||| Mirror tiled ||| Grid ||| Full
  where
    tiled  = ResizableTall 1 (3/100) (1/2) []
    g      = gap s
    -- smart_borders: no gaps and no border while a workspace shows one window
    spaced  = spacingRaw (smartB s) (Border g g g g) True (Border g g g g) True
    borders = if smartB s then NB.Never else NB.OnlyFloat

-- ── Window rules ─────────────────────────────────────────────────────────────

-- WM_CLASS without regard to case: apps change it between versions (pavucontrol is lowercase today).
classIs :: String -> Query Bool
classIs c = (map toLower <$> className) =? map toLower c

myManageHook :: ManageHook
myManageHook = composeAll
  [ isDialog                                  --> doCenterFloat
  , isInProperty "_NET_WM_WINDOW_TYPE" "_NET_WM_WINDOW_TYPE_SPLASH"  --> doCenterFloat
  , isInProperty "_NET_WM_WINDOW_TYPE" "_NET_WM_WINDOW_TYPE_UTILITY" --> doFloat
  , isInProperty "_NET_WM_WINDOW_TYPE" "_NET_WM_WINDOW_TYPE_NOTIFICATION" --> doIgnore
  , classIs "xfce4-appfinder"                --> doCenterFloat
  , classIs "pavucontrol"                    --> doCenterFloat
  , classIs "archlinux-logout.py"            --> doFullFloat
  , isFullscreen                              --> doFullFloat
  ]

-- ── Keys ─────────────────────────────────────────────────────────────────────

myKeys :: Settings -> [(String, X ())]
myKeys s =
  -- Applications & launchers
  [ ("M-<Return>",      spawn (term s))
  , ("M-t",             spawn (term s))
  , ("M-<KP_Enter>",    spawn (term s))
  , ("C-M1-<Return>",   spawn (term s))
  , ("C-M1-t",          spawn (term s))
  , ("<F12>",           spawn (term s))
  , ("C-M1-<End>",      spawn "alacritty -e btop")
  , ("M-S-<Return>",    spawn (fileMgr s))
  , ("M-S-<KP_Enter>",  spawn (fileMgr s))
  , ("M-S-f",           spawn (fileMgr s))
  , ("M-S-b",           spawn "vivaldi-stable")
  , ("M-S-n",           spawn "code")
  , ("M-S-m",           spawn "spotify")
  , ("M-<Space>",       spawn rofiApps)
  , ("M-r",             spawn rofiApps)
  , ("M-d",             spawn rofiApps)
  , ("M-S-d",           spawn "dmenu_run -i -nb '#2e3440' -nf '#e5e9f0' -sb '#88c0d0' -sf '#2e3440' -fn 'JetBrainsMono Nerd Font:size=11'")
  , ("M1-r",            spawn "rofi-theme-selector")
  , ("M-e",             spawn "code")
  , ("M-<F1>",          spawn "vivaldi-stable")
  , ("M-<F2>",          spawn "code")
  , ("M-<F3>",          spawn "inkscape")
  , ("M-<F4>",          spawn "gimp")
  , ("M-<F5>",          spawn "meld")
  , ("M-<F6>",          spawn "vlc")
  , ("M-<F7>",          spawn "virtualbox")
  , ("M-<F8>",          spawn (fileMgr s))
  , ("M-<F9>",          spawn "virt-manager")
  , ("M-<F10>",         spawn "spotify")
  , ("M-<F11>",         spawn rofiApps)
  , ("M-<F12>",         spawn rofiApps)
  , ("C-M1-v",          spawn "vivaldi-stable")
  , ("C-M1-f",          spawn "firefox")
  , ("C-M1-b",          spawn "brave")
  , ("C-M1-c",          spawn "chromium")
  , ("C-M1-g",          spawn "chromium")
  , ("C-M1-o",          spawn "opera")
  , ("C-M1-d",          spawn "obs")
  , ("C-M1-e",          spawn "archlinux-tweak-tool")
  , ("C-M1-a",          spawn "alacritty-tweak-tool")
  , ("C-M1-q",          spawn "alacritty-tweak-tool")
  , ("C-M1-s",          spawn "fish-tweak-tool")
  , ("C-M1-h",          spawn "kiro-twm-tweak-tool")
  , ("C-M1-z",          spawn "fastfetch-tweak-tool")
  , ("C-M1-w",          spawn "fastfetch-tweak-tool")
  , ("C-M1-p",          spawn "pamac-manager")
  , ("C-M1-i",          spawn "kiro-iso-builder")
  , ("C-M1-m",          spawn "mintstick -m iso")
  , ("C-M1-,",          spawn "mintstick -m iso")
  , ("C-S-<Escape>",    spawn "xfce4-taskmanager")
  , ("M1-<F2>",         spawn "xfce4-appfinder --collapsed")
  , ("M1-<F3>",         spawn "xfce4-appfinder")
  , ("M-v",             spawn "pavucontrol")
  , ("M-C-a",           spawn "pavucontrol")
  , ("C-M1-u",          spawn "pavucontrol")
  , ("M-C-S-a",         spawn "alacritty -e claude")

  -- Wallpaper (Variety)
  , ("M1-t",            spawn "variety -t")
  , ("M1-n",            spawn "variety -n")
  , ("M1-p",            spawn "variety -p")
  , ("M1-f",            spawn "variety -f")
  , ("M1-<Left>",       spawn "variety -p")
  , ("M1-<Right>",      spawn "variety -n")
  , ("M1-<Up>",         spawn "variety --toggle-pause")
  , ("M1-<Down>",       spawn "variety --resume")
  , ("M-C-<Space>",     spawn "variety --selector")

  -- Window management
  , ("M-q",             kill)
  , ("M-S-q",           kill)
  , ("M-S-c",           kill)
  , ("M-w",             kill)
  , ("M-C-q",           killAll)
  , ("M-f",             sendMessage (Toggle "Full"))
  , ("M-S-j",           windows W.swapDown)
  , ("M-S-k",           windows W.swapUp)
  , ("M-<Up>",          windows W.focusDown)
  , ("M-<Down>",        windows W.focusUp)
  , ("M-j",             windows W.focusDown)
  , ("M-C-j",           rotAllDown)
  , ("M-C-k",           rotAllUp)
  , ("M-C-S-<Return>",  windows W.swapMaster)

  -- Workspaces
  , ("M-<Tab>",         toggleWS)
  , ("M-<Left>",        prevWS)
  , ("M-<Right>",       nextWS)

  -- Layout & tiling
  , ("M-C-m",           sendMessage NextLayout)
  , ("M-h",             sendMessage Shrink)
  , ("M-l",             sendMessage Expand)
  , ("M-S-h",           sendMessage MirrorExpand)
  , ("M-S-l",           sendMessage MirrorShrink)
  , ("M-i",             sendMessage (IncMasterN 1))
  , ("M-n",             sendMessage (IncMasterN (-1)))
  , ("M-C-t",           toggleScreenSpacingEnabled >> toggleWindowSpacingEnabled)
  , ("M-C-i",           incScreenWindowSpacing 2)
  , ("M-C-d",           decScreenWindowSpacing 2)
  , ("M-C-S-d",         setScreenWindowSpacing (gap s))

  -- Multi-monitor
  -- by position on the desk (left to right), not xmonad's screen numbers (riker: middle, left, right)
  , ("M-,",             onPrevNeighbour def W.view)
  , ("M-.",             onNextNeighbour def W.view)
  , ("M-S-<Left>",      onPrevNeighbour def W.shift >> onPrevNeighbour def W.view)
  , ("M-S-<Right>",     onNextNeighbour def W.shift >> onNextNeighbour def W.view)

  -- Multimedia & hardware keys
  , ("<XF86AudioRaiseVolume>",    spawn "pamixer -i 5")
  , ("<XF86AudioLowerVolume>",    spawn "pamixer -d 5")
  , ("<XF86AudioMute>",           spawn "pamixer -t")
  , ("<XF86AudioMicMute>",        spawn "pamixer --default-source -t")
  , ("M1-<XF86AudioRaiseVolume>", spawn "pamixer -i 1")
  , ("M1-<XF86AudioLowerVolume>", spawn "pamixer -d 1")
  , ("<XF86AudioPlay>",           spawn "playerctl play-pause")
  , ("<XF86AudioNext>",           spawn "playerctl next")
  , ("<XF86AudioPrev>",           spawn "playerctl previous")
  , ("<XF86AudioStop>",           spawn "playerctl stop")
  , ("<XF86MonBrightnessUp>",     spawn "brightnessctl -c backlight set 5%+")
  , ("<XF86MonBrightnessDown>",   spawn "brightnessctl -c backlight set 5%-")

  -- Screenshots
  , ("M-u",             spawn "maim -s | xclip -selection clipboard -t image/png")
  , ("M-C-u",           spawn "maim | xclip -selection clipboard -t image/png")
  , ("<Print>",         spawn "scrot ~/Pictures/screenshot-%Y-%m-%d-%H%M%S.png")
  , ("C-<Print>",       spawn "xfce4-screenshooter")
  , ("C-S-<Print>",     spawn "gnome-screenshot -i")
  , ("M-C-<Print>",     spawn "flameshot gui")

  -- System & session
  , ("M-x",             spawn "archlinux-logout")
  , ("C-M1-k",          spawn "archlinux-logout")
  , ("C-M1-l",          spawn "archlinux-logout --settings")
  , ("C-M1-r",          spawn "archlinux-betterlockscreen")
  , ("M-C-l",           spawn "archlinux-betterlockscreen")
  , ("M-S-x",           spawn "kiro-powermenu")
  , ("M-C-s",           spawn "kiro-keybindings")
  , ("M-C-S-g",         spawn "gaming-tweak-tool")
  , ("M-C-S-v",         spawn "virtual-machine-tweak-tool")
  , ("M-k",             spawn "kiro-keybindings")
  , ("M-b",             spawn "polybar-msg cmd toggle")
  , ("M-S-<Space>",     spawn "polybar-msg cmd toggle")
  , ("M-g",             spawn "~/.config/xmonad/scripts/fastcompmgr-toggle.sh")
  , ("M-S-r",           spawn "xmonad --recompile && xmonad --restart")
  , ("M-C-S-r",         spawn "xmonad --recompile && xmonad --restart")
  , ("M-S-<Escape>",    spawn "xkill")
  , ("C-M1-<Delete>",   killAll)
  , ("C-M1-S-<Delete>", io exitSuccess)
  ]

-- Mouse, as ohmychadwm: Super+drag moves (tiled stays tiled, also onto another screen), Super+middle toggles floating,
-- Super+right-drag resizes.
myMouse :: [((ButtonMask, Button), Window -> X ())]
myMouse =
  [ ((mod4Mask, button1), \w -> focus w >> dragWindow w)
  , ((mod4Mask, button2), \w -> focus w >> toggleFloat w)
  , ((mod4Mask, button3), \w -> focus w >> mouseResizeWindow w >> windows W.shiftMaster)
  ]

-- The dock (Plank) stays above every window (Erik: "dock comes before everything else"). xmonad restacks the windows it
-- manages on every change and puts them over the dock it does not manage, so raise Plank again after each change.
raiseDock :: X ()
raiseDock = withDisplay $ \d -> do
  root <- asks theRoot
  (_, _, tops) <- io $ queryTree d root
  forM_ tops $ \w -> do
    hint <- io $ getClassHint d w
    when (map toLower (resClass hint) == "plank") $ io (raiseWindow d w)

-- Super+drag moves a window, to another screen too. xmonad's own drag floats it; a window that was tiled is put back
-- into the layout where it is dropped (Erik: "they should tile and not float"), a floating one stays floating.
dragWindow :: Window -> X ()
dragWindow w = whenX (isClient w) $ do
  wasFloating <- gets (M.member w . W.floating . windowset)
  withDisplay $ \d -> do
    io $ raiseWindow d w
    wa <- io $ getWindowAttributes d w
    (_, _, _, ox', oy', _, _, _) <- io $ queryPointer d w
    let ox = fromIntegral ox'
        oy = fromIntegral oy'
    mouseDrag (\ex ey -> do
                  io $ moveWindow d w (fromIntegral (fromIntegral (wa_x wa) + (ex - ox)))
                                      (fromIntegral (fromIntegral (wa_y wa) + (ey - oy)))
                  float w)
              (float w >> if wasFloating then windows W.shiftMaster else windows (W.sink w))

toggleFloat :: Window -> X ()
toggleFloat w = windows $ \s ->
  if M.member w (W.floating s) then W.sink w s
  else W.float w (W.RationalRect 0.15 0.15 0.7 0.7) s

-- Super+1..9 switch to a workspace, Super+Shift+1..9 send the window there.
-- QWERTY digits by default; the AZERTY number row on a Belgian layout.
-- `screens = 1 1 1 2 2 2 3 3 3` in kiro-settings (Premium's Workspaces per screen) gives a workspace its own screen,
-- 1 = the leftmost, 0 = any: Super+N then shows it on that screen and focuses it, Super+Shift+N carries the window
-- there. Without the line, or with 0, the keys work as before.
workspaceKeys :: Bool -> [Int] -> [((KeyMask, KeySym), X ())]
workspaceKeys azerty screens =
  concat [ [ ((mod4Mask, k), goTo n i)
           , ((shiftMask .|. mod4Mask, k), if n > 0 then windows (W.shift i) >> goTo n i else windows (W.shift i)) ]
         | (i, k, n) <- zip3 myWorkspaces keys (screens ++ repeat 0) ]
  where
    keys | azerty    = [xK_ampersand, xK_eacute, xK_quotedbl, xK_apostrophe, xK_parenleft,
                        xK_section, xK_egrave, xK_exclam, xK_ccedilla]
         | otherwise = [xK_1 .. xK_9]

goTo :: Int -> WorkspaceId -> X ()
goTo n ws
  | n <= 0    = windows (W.greedyView ws)
  | otherwise = do
      count <- gets (length . W.screens . windowset)
      sid   <- getScreen def (P (if n > count then 0 else n - 1))
      windows (maybe (W.greedyView ws) (`viewOnScreen` ws) sid)

myWorkspaces :: [String]
myWorkspaces = map show [1 .. 9 :: Int]

-- ── Layout reset ─────────────────────────────────────────────────────────────
-- `xmonad --restart` keeps every workspace's layout, and gap and smart borders live in the layout, so a changed
-- kiro-settings would only show at the next login. The TWM tools leave this marker before they restart xmonad:
-- then every workspace gets the layout built from the new settings. Super+Shift+R keeps your layouts.

resetLayoutsOnRequest :: FilePath -> X ()
resetLayoutsOnRequest marker = do
  requested <- io (doesFileExist marker)
  when requested $ do
    io (removeFile marker)
    broadcastMessage ReleaseResources
    fresh <- asks (layoutHook . config)
    windows (W.mapLayout (const fresh))

-- ── Main ─────────────────────────────────────────────────────────────────────

main :: IO ()
main = do
  home   <- getHomeDirectory
  s      <- readSettings (home ++ "/.config/xmonad/kiro-settings")
  rules  <- readRules (home ++ "/.config/xmonad/kiro-rules")
  azerty <- isBelgian
  xmonad . ewmhFullscreen . ewmh . docks . withUrgencyHook NoUrgencyHook
         $ def
    { terminal           = term s
    , modMask            = mod4Mask
    , workspaces         = myWorkspaces
    , borderWidth        = borderW s
    , focusedBorderColor = focusedCol s
    , normalBorderColor  = normalCol s
    , focusFollowsMouse  = followMouse s
    , clickJustFocuses   = False
    , layoutHook         = myLayout s
    , logHook            = raiseDock
    , manageHook         = ruleHook myWorkspaces rules <+> myManageHook <+> manageHook def
    , startupHook        = do
        setWMName "LG3D"   -- Java apps draw blank windows without it
        spawnOnce "~/.config/xmonad/autostart.sh"
        resetLayoutsOnRequest (home ++ "/.cache/xmonad/kiro-reset-layouts")
        -- step to the next screen and back: xmonad only publishes _NET_DESKTOP_VIEWPORT on a screen change, and
        -- polybar's pin-workspaces needs it (riker, three screens: bars showed all or none of the workspaces)
        onNextNeighbour def W.view >> onPrevNeighbour def W.view
    }
    `removeKeysP` ["M-p", "M-S-p", "M-S-/", "M-S-w", "M-S-e", "M-m"]
    `additionalKeysP` myKeys s
    `additionalMouseBindings` myMouse
    `additionalKeys` workspaceKeys azerty (homes s)
