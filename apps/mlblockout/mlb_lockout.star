"""Displays a running timer for the MLB lockout."""

load("render.star", "render")
load("time.star", "time")

LOCKOUT_START = time.parse_time("2026-12-02T00:01:00-05:00")
FRAME_COUNT = 15

def elapsed_parts(total_seconds):
    """Splits elapsed seconds into days, hours, minutes, and seconds.

    Args:
      total_seconds: The number of elapsed seconds.

    Returns:
      A tuple containing days, hours, minutes, and seconds.
    """
    days = total_seconds // 86400
    hours = (total_seconds % 86400) // 3600
    minutes = (total_seconds % 3600) // 60
    seconds = total_seconds % 60
    return days, hours, minutes, seconds

def two_digits(value):
    """Returns a number as two digits.

    Args:
      value: The number to format.

    Returns:
      A two-character string.
    """
    value_text = str(value)
    if value < 10:
        return "0" + value_text
    return value_text

def counter_frame(total_seconds):
    """Builds one one-second frame for the elapsed-time display.

    Args:
      total_seconds: The number of elapsed seconds for this frame.

    Returns:
      A centered Tidbyt render column.
    """
    days, hours, minutes, seconds = elapsed_parts(total_seconds)
    return render.Column(
        main_align = "center",
        cross_align = "center",
        children = [
            render.Text(
                content = "MLB LOCKOUT",
                font = "5x8",
                color = "#ffd54f",
            ),
            render.Text(
                content = str(days) + " Days",
                font = "tom-thumb",
                color = "#ffffff",
            ),
            render.Text(
                content = two_digits(hours) + " Hours",
                font = "tom-thumb",
                color = "#ffffff",
            ),
            render.Text(
                content = two_digits(minutes) + " Minutes",
                font = "tom-thumb",
                color = "#ffffff",
            ),
            render.Text(
                content = two_digits(seconds) + " Seconds",
                font = "tom-thumb",
                color = "#ff0000",
            ),
        ],
    )

def main(_config):
    """Renders the elapsed time since the lockout began.

    Args:
      _config: The app configuration, which this app does not use.

    Returns:
      The animated timer for the Tidbyt display.
    """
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
