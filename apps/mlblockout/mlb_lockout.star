"""Displays a running timer for the MLB lockout."""

load("render.star", "render")
load("time.star", "time")

LOCKOUT_START = time.parse_time("2026-12-02T00:01:00-05:00")
FRAME_COUNT = 15

def elapsed_parts(total_seconds):
    """Splits elapsed seconds into days, hours, minutes, and seconds."""
    days = total_seconds // 86400
    hours = (total_seconds % 86400) // 3600
    minutes = (total_seconds % 3600) // 60
    seconds = total_seconds % 60
    return days, hours, minutes, seconds

def two_digits(value):
    """Returns a number as two digits."""
    value_text = str(value)
    if value < 10:
        return "0" + value_text
    return value_text

def counter_frame(total_seconds):
    """Builds one one-second frame for the elapsed-time display."""
    days, hours, minutes, seconds = elapsed_parts(total_seconds)
    return render.Column(
        main_align = "center",
        cross_align = "center",
        children = [
            render.Text(
                content = "MLB LOCKOUT",
                font = "5x8",
                color = "#e53935",
            ),
            render.Text(
                content = str(days) + "d " + two_digits(hours) + "h",
                font = "5x8",
                color = "#ffffff",
            ),
            render.Text(
                content = two_digits(minutes) + "m " + two_digits(seconds) + "s",
                font = "5x8",
                color = "#ffd54f",
            ),
        ],
    )

def main(config):
    """Renders the elapsed time since the lockout began."""
    _ = config
    now = time.now()
    elapsed = now.unix - LOCKOUT_START.unix

    # Keep the readout at zero if the start date has not arrived yet.
    if elapsed < 0:
        elapsed = 0
    frames = []
    for offset in range(FRAME_COUNT):
        frames.append(counter_frame(elapsed + offset))
    return render.Root(
        delay = 1000,
        child = render.Animation(children = frames),
    )
