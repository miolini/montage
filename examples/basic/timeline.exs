# Minimal timeline example for Montage
# Evaluates to a map accepted by OfflineRenderer (expects a :tracks list)
%{
  fps: 30,
  duration: 300,
  tracks: [
    %{
      id: "track-1",
      clips: [
        %{
          id: "clip-1",
          start: 0,
          duration: 300,
          source: "assets/title.txt",
          kind: :text
        }
      ]
    }
  ]
}
