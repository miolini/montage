import Montage.DSL

# Configure font: use env MONTAGE_FONT_FILE if provided, otherwise :default
font = System.get_env("MONTAGE_FONT_FILE") || :default

headline_text = "Markets at Noon"
subhead_text = "Global indexes mixed amid earnings and rate uncertainty"

ticker_items = [
  "AAPL 183.24 +1.2%",
  "MSFT 331.10 -0.7%",
  "GOOGL 138.02 +0.3%",
  "AMZN 134.55 +0.9%",
  "TSLA 245.31 -2.1%",
  "NVDA 448.12 +0.5%",
  "META 302.88 +0.4%",
  "NFLX 402.77 -0.3%"
]

# 60s at 1080p60
timeline fps: 60, width: 1920, height: 1080, duration_s: 60 do
  [
    # Opening sting (2s)
    scene(at_s: 0, duration_s: 2) do
      [
        rect(x: 0, y: 0, w: 1920, h: 1080, color: "black"),
        # Temporary logo block to avoid full-black while text renderer is pending
        rect(x: 560, y: 490, w: 800, h: 100, color: "white"),
        text(x: 960, y: 540, text: "MONTAGE • FINANCIAL TV", font: font, size: 72, color: "black", align: :center)
      ]
    end,

    # Main program (58s)
    scene(at_s: 2, duration_s: 58) do
      [
        # Background
        rect(x: 0, y: 0, w: 1920, h: 1080, color: "#0b0c10"),

        # Top headline bar
        rect(x: 0, y: 0, w: 1920, h: 96, color: "#111418"),
        text(x: 180, y: 56, text: headline_text, font: font, size: 40, color: "#f2f2f2", align: :center),
        text(x: 960, y: 120, text: subhead_text, font: font, size: 28, color: "#cfd8dc", align: :center),

        # Central infographic placeholder
        rect(x: 260, y: 220, w: 1400, h: 640, color: "#1f2833"),
        text(x: 960, y: 260, text: "Infographic: Sector Performance", font: font, size: 36, color: "#f2f2f2", align: :center),
        # Faux bars
        rect(x: 320, y: 320, w: 220, h: 300, color: "#66fcf1"),
        rect(x: 600, y: 420, w: 220, h: 200, color: "#45a29e"),
        rect(x: 880, y: 360, w: 220, h: 260, color: "#66fcf1"),
        rect(x: 1160, y: 500, w: 220, h: 120, color: "#45a29e"),
        rect(x: 1440, y: 380, w: 220, h: 240, color: "#66fcf1"),

        # Bottom ticker bar
        rect(x: 0, y: 1000, w: 1920, h: 80, color: "#111418"),
        ticker(y: 1040, height: 40, speed_px_s: 300, items: ticker_items)
      ]
    end
  ]
end
