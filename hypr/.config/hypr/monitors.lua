-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
-- List current monitors and supported resolutions with: hyprctl monitors all

-- Straight 1x setup for low-resolution displays like 1080p or 1440p.
hl.env("GDK_SCALE", "1")
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

-- Desktop setup. Positions are logical pixels (after scale and rotation): LG stands 1080x2560, ASUS at 1.25 = 2752x1152,
-- so y = (2560 - 1152) / 2 centers ASUS on LG. Change both if scale changes.
hl.monitor({
  output = "desc:LG Electronics LG HDR WFHD 0x01010101",
  mode = "2560x1080@74.99",
  position = "0x0",
  scale = 1,
  transform = 1,
})
-- NOTE: 34" 3440x1440 = ~110 PPI vs ~96 on LG; 1.25 brings text back to size. Scale must divide both dimensions evenly.
hl.monitor({
  output = "desc:ASUSTek COMPUTER INC VG34WQML5A W7LMDW010959",
  mode = "3440x1440@240",
  position = "1080x704",
  scale = 1.25,
})
