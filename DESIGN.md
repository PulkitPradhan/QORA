# Shell design

The closed island reads as a narrow extension of the upper frame. When opened, it reveals a single surface with workspace controls first and media and system actions below. Use low-contrast interior divisions, a readable focus outline and consistent corner geometry. Green is reserved for the battery's normal state, and a muted blue is the default action accent.

| Token | Starting value |
| --- | --- |
| Frame | Graphite, 6 logical pixels, 24-pixel outside corners |
| Dark surface and raised control | #21262d and #303842 |
| Light surface and raised control | #f5f6f8 and #e5e9ee |
| Dark foreground and secondary | #edf2f7 and #abb7c6 |
| Default accent | #81baf7 |
| Compact, regular and generous spacing | 8, 12 and 18 pixels |
| Control and panel radii | 12 and 22 pixels |
| Motion | 220 ms geometry, out-cubic; zero in reduced-motion mode |
| Typography | Theme sans-serif, 13-pixel controls, 18-pixel headings |

Use original geometry and Qt system icons where useful. The built-in profile placeholder is the first character of the configured greeting. The decorative frame is always input-transparent.
