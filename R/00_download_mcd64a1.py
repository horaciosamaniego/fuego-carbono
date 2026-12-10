import earthaccess

earthaccess.login(persist=True)  # prompts once for Earthdata credentials

results = earthaccess.search_data(
    short_name="MCD64A1",
    version="061",
    bounding_box=(-76, -48, -67, -27),   # (west, south, east, north)
    temporal=("2001-01-01", "2025-12-31"),
)
print(f"{len(results)} granules found")

earthaccess.download(results, "data/raw/mcd64a1")
