"""Map Fiverr's top-level categories to CommiLink's four categories."""

FIVERR_TO_COMMILINK = {
    "Graphics & Design": "Design",
    "Programming & Tech": "Programming",
    "Video & Animation": "Video",
    "Writing & Translation": "Writing",
    # Data, Digital Marketing, Business, Music & Audio, Finance -> Other
}

def to_commilink(fiverr_category) -> str:
    if not isinstance(fiverr_category, str):
        return "Other"
    return FIVERR_TO_COMMILINK.get(fiverr_category.strip(), "Other")
