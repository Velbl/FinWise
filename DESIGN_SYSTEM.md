# Design System

A dark-themed design system for data-heavy dashboards and telemetry applications.

## Color Palette

### Core Colors

| Name | Hex | RGB | Usage |
|------|-----|-----|-------|
| Primary Accent (Mint) | `#4ECDC4` | rgb(78, 205, 196) | Highlights, selected states, primary actions |
| Dark Background | `#14161F` | rgb(20, 22, 31) | Page backgrounds |
| Card Background | `#1E2432` | rgb(30, 36, 50) | Cards, containers, elevated surfaces |
| Muted Text | `#9CA3AF` | rgb(156, 163, 175) | Secondary text, labels, disabled states |

### Data Visualization Colors

| Purpose | Hex | RGB |
|---------|-----|-----|
| Primary / Positive | `#4ECDC4` | rgb(78, 205, 196) |
| Secondary | `#4A9FFF` | rgb(74, 159, 255) |
| Tertiary | `#B084CC` | rgb(176, 132, 204) |
| Quaternary | `#FF8C42` | rgb(255, 140, 66) |
| Error / Negative | `#FF6B6B` | rgb(255, 107, 107) |
| Warning | `#FFB84D` | rgb(255, 184, 77) |
| Success | `#2ECC71` | rgb(46, 204, 113) |
| Critical | `#E74C3C` | rgb(231, 76, 60) |

### Opacity Variants

| State | Opacity |
|-------|---------|
| Subtle background | 15% (`0.15`) |
| Disabled / Inactive | 40% (`0.4`) |
| Secondary | 60% (`0.6`) |
| Shadow | 20% (`0.2`) |

---

## Typography

| Style | Size | Weight | Color | Usage |
|-------|------|--------|-------|-------|
| Page Title | 28px | Bold (700) | White | Main page headers |
| Section Header | 24px | Bold (700) | White | Section titles |
| Card Title | 14px | Semi-bold (600) | White | Card headers |
| Body Large | 16px | Regular (400) | White | Primary content |
| Body Medium | 14px | Regular (400) | White | Secondary content |
| Caption | 12px | Medium (500) | `#9CA3AF` | Labels, hints |
| Chart Value | 10-16px | Bold (700) | White | Data labels, tooltips |

### Special Text

- **Negative letter-spacing** (-1px): App name / branding
- **Positive letter-spacing** (+0.5px): Taglines

---

## Spacing

| Size | Value | Usage |
|------|-------|-------|
| XS | 4px | Minimal gaps |
| S | 8px | Tight spacing, list gaps |
| M | 16px | Standard padding |
| L | 24px | Section spacing |
| XL | 32px | Major section gaps |

### Page Margins

- Mobile (<600px): 16px horizontal
- Tablet (≥600px): 40px horizontal

---

## Border Radius

| Size | Value | Usage |
|------|-------|-------|
| Small | 8px | Buttons, selection highlights |
| Medium | 12px | Popups, tooltips, small containers |
| Large | 20px | Standard cards |
| XL | 24px | Large containers, main chart cards |
| Full | 50% / circular | Avatars, nav indicators |

---

## Shadows

Standard card shadow:

```css
box-shadow: 0 4px 10px rgba(0, 0, 0, 0.2);
```

| Property | Value |
|----------|-------|
| Color | Black @ 20% opacity |
| Blur | 10px |
| Offset X | 0 |
| Offset Y | 4px |

---

## Components

### Cards

```
Background: #1E2432
Border Radius: 20px
Padding: 14-16px
Shadow: 0 4px 10px rgba(0, 0, 0, 0.2)
```

### Buttons

**Primary (Solid)**
```
Background: White
Text Color: #14161F
Border Radius: 16px
Elevation: 0
```

**Secondary (Outline)**
```
Background: Transparent
Border: 1px solid #4ECDC4
Text Color: #4ECDC4
Border Radius: 8px
```

**Selected State**
```
Background: #4ECDC4 @ 15% opacity
Border: 1px solid #4ECDC4
Border Radius: 8px
```

### Navigation

**Selected Item**
```
Background: #4ECDC4 (solid circle)
Icon Color: #14161F
Size: 56x56px
```

**Unselected Item**
```
Icon Color: White @ 40% opacity
Text Color: White @ 40% opacity
```

### Tooltips / Popups

```
Background: #1E2432
Border Radius: 12px
Padding: 16px horizontal, 12px vertical
```

### Dividers

```
Color: White @ 24% opacity
Thickness: 1px
```

---

## Charts

### Line Styling

| Property | Value |
|----------|-------|
| Line Width | 3px |
| Curved | Yes |
| Stroke Cap | Rounded |
| Dot Radius | 4px |
| Dot Stroke | 2px white |

### Grid

```
Horizontal Lines: Yes
Vertical Lines: Yes
Color: Gray
```

### Tooltip

```
Background: #1E2432
Border Radius: 12px
Padding: 16px × 12px
Text: White, Bold, 16px
```

### Selection Line (Vertical)

```
Color: #4ECDC4 @ 50% opacity
Width: 2px
Pattern: Dashed [5, 5]
```

### Gradient Fill (Below Line)

```
Top: Line color @ 20% opacity
Bottom: Line color @ 0% opacity
Direction: Top to Bottom
```

---

## Progress Indicators

### Circular

```
Stroke Width: 8px
Background: White @ 10% opacity
Active Color: #4ECDC4 (normal), #FF6B6B (error)
```

### Color Thresholds

| Condition | Color |
|-----------|-------|
| < 90% | `#4ECDC4` (Mint) |
| 90-99% | `#FFB84D` (Warning) |
| ≥ 100% | `#FF6B6B` (Red) |

---

## Animation

| Type | Duration | Curve |
|------|----------|-------|
| Container transitions | 200ms | ease-in-out |
| Chart updates | 150ms | ease-in-out |
| Loading animations | 1500ms | ease-in-out |

---

## Responsive Breakpoints

| Breakpoint | Width | Adjustments |
|------------|-------|-------------|
| Mobile | < 600px | Single column, 16px margins |
| Tablet | ≥ 600px | Multi-column grids, 40px margins |

---

## Design Tokens (Code Reference)

```dart
// Core Colors
const primaryAccent = Color(0xFF4ECDC4);
const darkBackground = Color(0xFF14161F);
const cardBackground = Color(0xFF1E2432);
const mutedText = Color(0xFF9CA3AF);

// Data Colors
const dataBlue = Color(0xFF4A9FFF);
const dataPurple = Color(0xFFB084CC);
const dataOrange = Color(0xFFFF8C42);
const dataRed = Color(0xFFFF6B6B);
const dataYellow = Color(0xFFFFB84D);
const dataGreen = Color(0xFF2ECC71);

// Spacing
const spacingXS = 4.0;
const spacingS = 8.0;
const spacingM = 16.0;
const spacingL = 24.0;
const spacingXL = 32.0;

// Radius
const radiusS = 8.0;
const radiusM = 12.0;
const radiusL = 20.0;
const radiusXL = 24.0;
```