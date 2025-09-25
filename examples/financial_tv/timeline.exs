import Montage.DSL

# Use real font if available
font = System.get_env("MONTAGE_FONT_FILE") || :default

# Content strings
show_title_main = "BLOOMBERG"
show_title_sub = "WEST"
presenters = "EMILY CHANG   CORY JOHNSON"
infographic_title = "Infographic: Sector Performance"
lower_headline = "KKR-LED GROUP AGREES TO BUY MEOW MIX MAKER DEL MONTE FOODS FOR $4 BILLION"

# Tickers (sample)
stock_ticker = [
  "ORCL 27.81 ▼0.61",
  "AAPL 315.22 ▲0.71",
  "MSFT 26.92 ▲0.02",
  "XOM 65.10 ▼0.12",
  "TSLA 245.31 ▼2.1%"
]
news_ticker = [
  "MARKETS AT NOON: US STOCKS MIXED AS EARNINGS SEASON CONTINUES",
  "FED REMAINS CAUTIOUS AHEAD OF JULY MEETING",
  "OIL PRICES STABILIZE AFTER INVENTORY BEAT",
  "GLOBAL PMIS SHOW MODEST EXPANSION"
]

palette = %{
  bg: "#000000",
  rail: "#ffffff",
  badge_orange: "#ff8c42",
  light: "#ffffff",
  dim: "#cfd8dc",
  primary: "#66fcf1",
  green: "#00c853",
  red: "#ff5252",
  accent: "#0c8fb6"
}

left_margin = 60
right_rail_x = 1470
right_rail_w = 400
bottom_bar_h = 78
index_card_h = 84

# 60s at 1080p60
timeline fps: 60, width: 1920, height: 1080, duration_s: 60 do
  [
    # Main program scene (58s)
    scene(at_s: 2, duration_s: 58) do
      [
        # Background
        rect(x: 0, y: 0, w: 1920, h: 1080, color: palette.bg),

        # Right rail
        rect(x: right_rail_x, y: 16, w: right_rail_w, h: 740, color: palette.rail),
        rect(x: right_rail_x, y: 16, w: right_rail_w, h: 96, color: "#ffffff"),
        text(x: right_rail_x + 16, y: 56, text: "JPMORGAN", font: font, size: 44, color: "#000000", align: :left),
        text(x: right_rail_x + 16, y: 92, text: "GROWING", font: font, size: 28, color: "#000000", align: :left),
        rect(x: right_rail_x, y: 112, w: right_rail_w, h: 92, color: "#0db049"),
        text(x: right_rail_x + 24, y: 164, text: "2,000", font: font, size: 64, color: palette.light, align: :left, shadow: true),
        text(x: right_rail_x + 260, y: 172, text: "NEW BRANCHES", font: font, size: 24, color: palette.light, align: :left, shadow: true),
        rect(x: right_rail_x, y: 208, w: right_rail_w, h: 44, color: "#ffffff"),
        text(x: right_rail_x + 16, y: 236, text: "IN THE NEXT 5 YEARS", font: font, size: 26, color: "#000000", align: :left),
        rect(x: right_rail_x + 16, y: 260, w: right_rail_w - 32, h: 180, color: "#e9f7ff"),
        rect(x: right_rail_x + 24, y: 392, w: right_rail_w - 48, h: 44, color: "#ffffff"),
        text(x: right_rail_x + 32, y: 420, text: "JPM LEADING BANKS HIGHER", font: font, size: 20, color: "#000000", align: :left),
        # List
        rect(x: right_rail_x + 16, y: 444, w: right_rail_w - 32, h: 44, color: "#efefef"),
        text(x: right_rail_x + 28, y: 472, text: "JPMORGAN", font: font, size: 22, color: "#000000", align: :left),
        text(x: right_rail_x + right_rail_w - 28, y: 472, text: "▲ 2.41%", font: font, size: 22, color: palette.green, align: :right),
        rect(x: right_rail_x + 16, y: 488, w: right_rail_w - 32, h: 44, color: "#f7f7f7"),
        text(x: right_rail_x + 28, y: 516, text: "WELLS FARGO", font: font, size: 22, color: "#000000", align: :left),
        text(x: right_rail_x + right_rail_w - 28, y: 516, text: "▼ 3.27%", font: font, size: 22, color: palette.red, align: :right),
        rect(x: right_rail_x + 16, y: 532, w: right_rail_w - 32, h: 44, color: "#efefef"),
        text(x: right_rail_x + 28, y: 560, text: "BANK OF AMERICA", font: font, size: 22, color: "#000000", align: :left),
        text(x: right_rail_x + right_rail_w - 28, y: 560, text: "▲ 0.22%", font: font, size: 22, color: palette.green, align: :right),
        rect(x: right_rail_x + 16, y: 576, w: right_rail_w - 32, h: 44, color: "#f7f7f7"),
        text(x: right_rail_x + 28, y: 604, text: "CITIGROUP", font: font, size: 22, color: "#000000", align: :left),
        text(x: right_rail_x + right_rail_w - 28, y: 604, text: "▲ 0.10%", font: font, size: 22, color: palette.green, align: :right),

        # Left hero headline
        text(x: left_margin, y: 280, text: show_title_main, font: font, size: 180, color: "#9ebbd6", align: :left, shadow: true),
        text(x: left_margin, y: 430, text: show_title_sub, font: font, size: 200, color: "#e6eef6", align: :left, shadow: true),
        rect(x: left_margin - 40, y: 360, w: 80, h: 100, color: palette.badge_orange),
        text(x: left_margin, y: 520, text: presenters, font: font, size: 56, color: palette.light, align: :left, shadow: true),

        # Black band + orange badge
        rect(x: 0, y: 840, w: 1920, h: 78, color: "#0a0a0a"),
        rect(x: 12, y: 846, w: 280, h: 64, color: palette.badge_orange),
        text(x: 150, y: 884, text: "Bloomberg <HD>", font: font, size: 28, color: palette.light, align: :center, shadow: true),
        ticker(y: 880, height: 26, speed_px_s: 320, items: stock_ticker, x_offset: 320, color: "#ffffff", box: true),

        # Index cards row
        rect(x: 104, y: 916, w: 220, h: index_card_h, color: "#0c5b20"),
        text(x: 214, y: 952, text: "NAS 2115.53 ▲1.14%", font: font, size: 22, color: palette.light, align: :center),
        rect(x: 348, y: 916, w: 220, h: index_card_h, color: "#0c5b20"),
        text(x: 458, y: 952, text: "AMEX 2117.37 ▲0.56%", font: font, size: 22, color: palette.light, align: :center),
        rect(x: 592, y: 916, w: 220, h: index_card_h, color: "#8b2212"),
        text(x: 702, y: 952, text: "10-YR 2.80 ▼0.01", font: font, size: 22, color: palette.light, align: :center),
        rect(x: 836, y: 916, w: 220, h: index_card_h, color: "#0c5b20"),
        text(x: 946, y: 952, text: "2-YR 0.45 ▲0.06", font: font, size: 22, color: palette.light, align: :center),
        rect(x: 1080, y: 916, w: 220, h: index_card_h, color: "#0c5b20"),
        text(x: 1190, y: 952, text: "VIX 17.97 ▲2.04%", font: font, size: 22, color: palette.light, align: :center),

        # White lower-third
        rect(x: 0, y: 984, w: 1920, h: 96, color: "#ffffff"),
        rect(x: 0, y: 980, w: 1920, h: 4, color: palette.accent),
        rect(x: 12, y: 996, w: 150, h: 72, color: "#0b4f7a"),
        text(x: 87, y: 1018, text: "8:48 ET", font: font, size: 22, color: palette.light, align: :center),
        text(x: 87, y: 1044, text: "2 JUN", font: font, size: 20, color: palette.light, align: :center),
        text(x: 190, y: 1036, text: lower_headline, font: font, size: 30, color: "#000000", align: :left),

        # Lower news ticker (black text, transparent)
        ticker(y: 1006, height: 26, speed_px_s: 260, items: news_ticker, x_offset: 190, color: "#000000", box: false)
      ]
    end
  ]
end
