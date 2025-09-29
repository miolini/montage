import Montage.DSL

# Use real font if available
font = System.get_env("MONTAGE_FONT_FILE") || :default

# Content strings
show_title_main = "FOUNDATION"
show_title_sub = "TV"
presenters = "EMILY SELDON   CORY DAWN"
infographic_title = "Infographic: Emperior Performance"
lower_headline = "FOUNDATION CONSORTIUM ACQUIRES TERMINUS ATOMICS CORPORATION FOR 4 TRILLION CREDITS"

# Tickers (sample)
stock_ticker = [
  "GALSP 1247.83 ▲2.14",
  "ENCGL 892.45 ▼1.23",
  "TRNTR 3405.12 ▲0.87",
  "FOUND 567.29 ▲4.52",
  "ANCRN 234.67 ▼3.18",
  "TERMS 1089.34 ▲1.95",
  "KORLL 445.78 ▼2.41",
  "SYSHL 2156.90 ▲3.67",
  "KALGA 789.23 ▲0.54",
  "SWNNA 623.45 ▼1.89",
  "ASKNE 1534.67 ▲2.33",
  "SMRNO 398.12 ▼4.12",
  "IFNIA 901.56 ▲1.78",
  "VEGA 1678.34 ▼0.96",
  "ALPHA 2890.45 ▲5.21",
  "COMPR 456.89 ▲0.43",
  "RADOL 734.12 ▼2.67",
  "HORIS 1923.56 ▲1.34"
]
news_ticker = [
  "TRANTOR UPDATE: EMPEROR CLEON XIII ADDRESSES GALACTIC COUNCIL ON OUTER RIM STABILITY",
  "PSYCHOHISTORY FOUNDATION ANNOUNCES BREAKTHROUGH IN CRISIS PREDICTION MODELS",
  "TERMINUS COLONY REPORTS 47% GROWTH IN NUCLEAR GENERATOR EXPORTS",
  "ANACREON-SMYRNO TRADE DISPUTE ESCALATES AS IMPERIAL MEDIATORS WITHDRAW",
  "ENCYCLOPEDIA GALACTICA PROJECT REACHES 116,000 VOLUMES MILESTONE",
  "GALACTIC SPIRIT SHARES SURGE 12% ON NEW HYPERDRIVE EFFICIENCY PATENTS",
  "IMPERIAL NAVY DEPLOYS ADDITIONAL CRUISERS TO SIRIUS SECTOR AMID PIRACY CONCERNS",
  "SAYSHELL UNION PETITIONS FOR INCREASED REPRESENTATION IN IMPERIAL SENATE",
  "SELDON PLAN CONTROVERSY: OPPOSITION GROUPS CALL FOR INDEPENDENT AUDIT",
  "TRADING GUILD REPORTS RECORD ATOMICS SHIPMENTS TO PERIPHERY KINGDOMS",
  "KORELL REPUBLIC DEFAULTS ON IMPERIAL TRIBUTE PAYMENTS - SANCTIONS EXPECTED",
  "FOUNDATION TRADERS BREAK MONOPOLY ON MICRO-NUCLEAR TECHNOLOGY IN SIWENNA PROVINCE"
]

palette = %{
  bg: "#0d1117",
  bg_medium: "#1a1f2e",
  bg_light: "#252c3d",
  rail: "#ffffff",
  rail_alt: "#f0f2f5",
  rail_dark: "#e8eaed",
  badge_red: "#c62828",
  light: "#ffffff",
  text_dark: "#1a1a1a",
  text_medium: "#666666",
  text_light: "#b0b8c1",
  dim: "#9ca3af",
  primary: "#1e88e5",
  primary_light: "#42a5f5",
  green: "#43a047",
  red: "#e53935",
  accent: "#0277bd",
  accent_line: "#00bcd4"
}

left_margin = 60
right_rail_x = 1470
right_rail_w = 400

# Live timeline (unbounded)
timeline fps: 60, width: 1920, height: 1080, duration_s: :infinity do
  [
    scene(at_s: 0, duration_s: :infinity) do
      [
        # Background
        rect(x: 0, y: 0, w: 1920, h: 1080, color: palette.bg),

        # Right rail - premium design with border
        rect(x: right_rail_x - 2, y: 32, w: 2, h: 688, color: palette.accent_line),
        rect(x: right_rail_x, y: 32, w: right_rail_w, h: 688, color: palette.rail),

        # Header section with gradient effect
        rect(x: right_rail_x, y: 32, w: right_rail_w, h: 72, color: palette.bg_light),
        rect(x: right_rail_x, y: 32, w: right_rail_w, h: 2, color: palette.primary),
        text(x: right_rail_x + 20, y: 60, text: "TERMINUS ATOMICS", font: font, size: 34, color: palette.primary_light, align: :left, shadow: true),
        text(x: right_rail_x + 20, y: 88, text: "EXPANDING", font: font, size: 20, color: palette.text_light, align: :left),

        # Key stat with better layout
        rect(x: right_rail_x, y: 104, w: right_rail_w, h: 84, color: palette.green),
        text(x: right_rail_x + 20, y: 148, text: "2,000", font: font, size: 52, color: palette.light, align: :left, shadow: true),
        text(x: right_rail_x + 190, y: 138, text: "NEW", font: font, size: 20, color: palette.light, align: :left, shadow: true),
        text(x: right_rail_x + 190, y: 162, text: "REACTORS", font: font, size: 20, color: palette.light, align: :left, shadow: true),

        # Subheading
        rect(x: right_rail_x, y: 188, w: right_rail_w, h: 40, color: palette.rail_dark),
        text(x: right_rail_x + 20, y: 214, text: "ACROSS PERIPHERY KINGDOMS", font: font, size: 17, color: palette.text_medium, align: :left),

        # Market leaders header with separator
        rect(x: right_rail_x, y: 228, w: right_rail_w, h: 44, color: palette.bg_light),
        rect(x: right_rail_x + 20, y: 272, w: right_rail_w - 40, h: 1, color: palette.primary),
        text(x: right_rail_x + 20, y: 256, text: "MARKET LEADERS", font: font, size: 20, color: palette.primary_light, align: :left, shadow: true),

        # Stock list - improved spacing and visual hierarchy
        rect(x: right_rail_x, y: 276, w: right_rail_w, h: 56, color: palette.rail_alt),
        rect(x: right_rail_x, y: 276, w: 4, h: 56, color: palette.green),
        text(x: right_rail_x + 20, y: 310, text: "TERMINUS ATOMICS", font: font, size: 22, color: palette.text_dark, align: :left),
        text(x: right_rail_x + right_rail_w - 20, y: 310, text: "▲ 2.41%", font: font, size: 22, color: palette.green, align: :right),

        rect(x: right_rail_x, y: 332, w: right_rail_w, h: 56, color: palette.rail),
        rect(x: right_rail_x, y: 332, w: 4, h: 56, color: palette.red),
        text(x: right_rail_x + 20, y: 366, text: "GALACTIC SPIRIT", font: font, size: 22, color: palette.text_dark, align: :left),
        text(x: right_rail_x + right_rail_w - 20, y: 366, text: "▼ 3.27%", font: font, size: 22, color: palette.red, align: :right),

        rect(x: right_rail_x, y: 388, w: right_rail_w, h: 56, color: palette.rail_alt),
        rect(x: right_rail_x, y: 388, w: 4, h: 56, color: palette.green),
        text(x: right_rail_x + 20, y: 422, text: "ENCYCLOPEDISTS GUILD", font: font, size: 21, color: palette.text_dark, align: :left),
        text(x: right_rail_x + right_rail_w - 20, y: 422, text: "▲ 0.22%", font: font, size: 22, color: palette.green, align: :right),

        rect(x: right_rail_x, y: 444, w: right_rail_w, h: 56, color: palette.rail),
        rect(x: right_rail_x, y: 444, w: 4, h: 56, color: palette.green),
        text(x: right_rail_x + 20, y: 478, text: "TRANTOR IMPERIAL", font: font, size: 22, color: palette.text_dark, align: :left),
        text(x: right_rail_x + right_rail_w - 20, y: 478, text: "▲ 0.10%", font: font, size: 22, color: palette.green, align: :right),

        # Main branding - premium look with accent
        rect(x: 0, y: 220, w: 6, h: 280, color: palette.accent_line),
        text(x: left_margin, y: 280, text: show_title_main, font: font, size: 156, color: palette.primary_light, align: :left, shadow: true),
        text(x: left_margin, y: 420, text: show_title_sub, font: font, size: 176, color: palette.light, align: :left, shadow: true),
        rect(x: left_margin, y: 440, w: 600, h: 3, color: palette.accent_line),
        text(x: left_margin, y: 500, text: presenters, font: font, size: 44, color: palette.text_light, align: :left),

        # Stock ticker band - polished design
        rect(x: 0, y: 848, w: 1920, h: 68, color: palette.bg_medium),
        rect(x: 0, y: 848, w: 1920, h: 3, color: palette.accent_line),
        rect(x: 24, y: 860, w: 240, h: 44, color: palette.badge_red),
        rect(x: 24, y: 860, w: 6, h: 44, color: palette.red),
        text(x: 144, y: 888, text: "IMPERIAL HOLOVISION HD", font: font, size: 19, color: palette.light, align: :center, shadow: true),
        ticker(y: 884, height: 22, speed_px_s: 320, items: stock_ticker, x_offset: 284, color: palette.light, box: true, box_color: palette.bg_medium),

        # Lower third - premium design
        rect(x: 0, y: 992, w: 1920, h: 88, color: palette.rail),
        rect(x: 0, y: 992, w: 1920, h: 4, color: palette.accent),
        rect(x: 0, y: 996, w: 1920, h: 2, color: palette.accent_line),

        # Time and LIVE indicator with better styling
        rect(x: 24, y: 1004, w: 132, h: 64, color: palette.bg_light),
        rect(x: 24, y: 1004, w: 4, h: 64, color: palette.accent_line),
        text(x: 90, y: 1030, text: "17:48 GT", font: font, size: 20, color: palette.light, align: :center),
        rect(x: 54, y: 1048, w: 72, h: 20, color: palette.badge_red),
        text(x: 90, y: 1061, text: "LIVE", font: font, size: 15, color: palette.light, align: :center),

        # News headline with better hierarchy
        text(x: 176, y: 1024, text: lower_headline, font: font, size: 30, color: palette.text_dark, align: :left),

        # News ticker with readable background
        rect(x: 176, y: 1050, w: 1720, h: 26, color: palette.red),
        ticker(y: 1058, height: 18, speed_px_s: 280, items: news_ticker, x_offset: 176, color: palette.light, box: false)
      ]
    end
  ]
end
