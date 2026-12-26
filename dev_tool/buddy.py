"""Small animated terminal portraits for the cockpit side panel."""
RESET = "\033[0m"

# Left half of the supplied buddy, drawn at terminal resolution.
HALF = (
    "          ",
    "   hhhhhhh",
    "  hbbbbbbb",
    "  bbbbbbbb",
    "  bbdbbbbb",
    "  bbdpdbbb",
    "  bbbdppdb",
    "ssbbbddddb",
    "sbbbbbbbbb",
    "  bbbbbbbb",
    "  ssssssss",
    "  sb sb   ",
    "  ss ss   ",
)


def portrait(width, height, frame, cursed=False):
    if width < 20 or height < 16:
        return ["(ˋ‿ˊ)"[:width].center(width)]
    phase = frame % 32
    palette = {" ": None, "h": (170, 122, 255), "b": (124, 65, 242),
               "s": (88, 37, 188), "d": (35, 9, 60),
               "p": (255, 64, 225) if cursed else (226, 132, 255),
               "*": (255, 220, 255)}
    half = list(HALF)
    if cursed:
        half[0:3] = ["  p       ", "  sd hhhhh", "  ssdbbbbb"]
        if phase in (6, 7, 8, 9):
            half[6] = "  bbbd*pdb"
        if phase in (7, 8):
            half[8] = "sbbbbbbdbb"
            half[9] = "  bbbbbbdd"
    if phase == 22:
        half[4:8] = ["  bbbbbbbb", "  bbdbbbbb", "  bbbddddb", "ssbbbbbbbb"]
    # One spare pixel row keeps the whole silhouette in view as it floats.
    half.insert(0 if phase % 16 < 8 else len(half), " " * 10)
    grid = [line + line[::-1] for line in half]
    if cursed and width >= 24:
        grid = ["  " + line + "  " for line in grid]
        for tick, x in ((phase, 1), ((phase + 12) % 32, 22)):
            if tick < 6:
                y = 6 - tick
                grid[y] = grid[y][:x] + ("*" if tick == 3 else "p") + grid[y][x+1:]
    left = " " * ((width - len(grid[0])) // 2)
    return [left + "".join(cell(palette[a], palette[b]) for a, b in zip(top, bottom))
            for top, bottom in zip(grid[::2], grid[1::2])]


def cell(top, bottom):
    if not top and not bottom:
        return " "
    r, g, b = top or bottom
    fg = f"\033[38;2;{r};{g};{b}m"
    if top and bottom:
        r, g, b = bottom
        return f"{fg}\033[48;2;{r};{g};{b}m▀{RESET}"
    return fg + ("▀" if top else "▄") + RESET


# Braille dots preserve the supplied knot silhouette in a text-only pane.
CODEX_MARK = (
    "    ⢀⣤⣶⣿⣿⣿⣶⣤⣤⣤⣤⣀",
    "   ⣠⣿⡿⢉⣠⣴⣿⠿⠛⣋⠙⠻⢿⣷⡄",
    " ⣴⣿⣿⣿⡇⢸⣿⢋⣤⣶⣿⠿⣿⣶⣬⣿⣿",
    "⣸⣿⠋⢸⣿⡃⢸⣿⠿⠛⠻⢿⣶⣤⣉⠛⢿⣿⣄",
    "⢹⣿⣆⠸⣿⣷⣾⣿   ⢰⣿⡟⢿⣷ ⢻⣿⡆",
    " ⢹⣿⣷⣦⣉⠛⢿⣷⣶⣾⣿⣿⡇⢸⣿⢀⣼⣿⠇",
    " ⠸⣿⣯⠙⠿⣿⡿⠟⠛⣡⣼⣿⠇⢸⣿⣿⡿⠋",
    "  ⠙⢿⣷⣦⣤⣤⣶⣿⠿⠋⢁⣠⣿⡟⠁",
    "    ⠈⠉⠉⠉⠛⠿⣿⣿⣿⠿⠋",
)


def codex_mark(width, height, frame):
    if width < 20 or height < 28:
        return ["CODEX"[:width].center(width)]
    left = " " * ((width - 20) // 2)
    pulse = (0, 10, 20, 30, 40, 30, 20, 10)[frame % 8]
    lines = []
    for y, line in enumerate(CODEX_MARK):
        light = 190 + pulse - 12 * abs(y - 4)
        lines.append(f"{left}\033[38;2;{light};{light+12};{light+24}m{line}{RESET}")
    return lines


def render(agent, width, height, frame):
    if agent == "codex":
        return codex_mark(width, height, frame)
    return portrait(width, height, frame, agent == "claude-cursed")
