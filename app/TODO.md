# TODO - Universal Calculator App

**Vision**: A comprehensive, free, open-source calculator application that serves all academic, engineering, and professional needs without compromise.

---

**Status marks:** `[x]` done, `[~]` available but some of the listed details may be missing, `[ ]` not started. The code is explained in [docs/ARCHITECTURE.md](../docs/ARCHITECTURE.md).

---

## 🎯 Project Goals

1. **Universal Coverage** - Handle every calculation need from basic arithmetic to advanced engineering
2. **100% Free** - No paywalls, no ads, completely open-source
3. **Academic Excellence** - Full Casio fx-991EX emulation + extended features
4. **Professional Tools** - Engineering, finance, health, and specialized calculators
5. **User Experience** - Beautiful, intuitive, accessible interface
6. **Cross-Platform** - Flutter-based for Android, iOS, Web, Desktop

---

## ✅ PHASE 1: CORE FOUNDATION (COMPLETE)

### Scientific Calculator - DONE ✓

- [x] Casio fx-991EX button layout
- [x] SHIFT/ALPHA/HYP modes
- [x] All trig functions (normal + hyperbolic + inverse)
- [x] Logarithms (ln, log, exp)
- [x] Powers and roots (x², x³, xⁿ, √, ³√, ⁿ√)
- [x] Complex number support
- [x] Matrix operations (basic)
- [x] Memory variables (A-F, X-Z, M, Ans)
- [x] Angle modes (RAD/DEG)

### Advanced Math Engine - DONE ✓

- [x] Complex arithmetic
- [x] Matrix operations (det, transpose, multiply)
- [x] Base-N mode (Binary, Octal, Hex, Decimal)
- [x] Engineering notation
- [x] Exact fractions mode
- [x] Expression parser with proper precedence
- [x] Variable storage and custom functions

### Casio Modes - DONE ✓

- [x] STAT mode (1-Var & 2-Var statistics)
- [x] EQN mode (Polynomial & Simultaneous equations)
- [x] TABLE mode (Function table generator)
- [x] VECTOR mode (2D/3D vector operations)

### Core Pages - DONE ✓

- [x] Matrix calculator (add, subtract, multiply, inverse, determinant)
- [x] Base-N calculator (bin, oct, dec, hex conversions)
- [x] Modulo calculator (modular arithmetic)
- [x] Unit converter (56 categories, 215 units)
- [x] Custom functions (define, save, test)

### Theme System - DONE ✓

- [x] Multiple dark themes (10+)
- [x] Multiple light themes (10+)
- [x] Theme persistence
- [x] Beautiful color schemes
- [x] Accessible contrast

---

## 🚧 PHASE 2: GEOMETRY & SHAPES

### Priority: HIGH | Timeline: 2-3 weeks

### 2D Shapes Calculator

- [x] **Circle**: Area, Circumference, Arc length, Sector area
- [x] **Triangle**: Area (Heron's formula, base×height), Perimeter, Angles, Special triangles
- [x] **Rectangle/Square**: Area, Perimeter, Diagonal
- [x] **Parallelogram**: Area, Perimeter
- [x] **Trapezoid**: Area, Perimeter
- [x] **Rhombus**: Area, Perimeter
- [x] **Regular Polygon**: Area, Perimeter (3-12 sides)
- [x] **Ellipse**: Area, Perimeter (approximation)
- [x] **Annulus**: Area (ring)
- [x] **Sector/Segment**: Area calculations

### 3D Shapes Calculator

- [x] **Cube**: Volume, Surface area, Diagonal
- [x] **Cuboid/Box**: Volume, Surface area, Diagonal
- [x] **Sphere**: Volume, Surface area
- [x] **Cylinder**: Volume, Surface area (lateral + total)
- [x] **Cone**: Volume, Surface area, Slant height
- [~] **Pyramid**: Volume, Surface area (square, triangular) _(open: triangular base other than equilateral)_
- [~] **Prism**: Volume, Surface area (triangular, hexagonal) _(open: triangular prism surface area)_
- [x] **Torus**: Volume, Surface area
- [x] **Ellipsoid**: Volume approximation
- [x] **Frustum**: Volume (cone, pyramid)

### Coordinate Geometry

- [x] **Distance**: Between two points (2D/3D)
- [x] **Midpoint**: Between two points
- [x] **Slope**: Line slope calculator
- [x] **Line equation**: Point-slope, slope-intercept, standard form
- [x] **Circle equation**: Center-radius, general form
- [x] **Intersection**: Line-line, line-circle
- [x] **Area of polygon**: Given vertices

---

## 🚧 PHASE 3: WIDGETS & QUICK ACCESS (PRIORITY)

### Priority: HIGH | Timeline: 1-2 weeks

### Home Screen Widgets

- [x] **Floating Calculator** over other apps (Android)
- [x] **Mini Calculator Widget**

  - Basic operations (+, -, ×, ÷)
  - Memory function
  - 4×4 button layout
  - Resizable (small, medium, large)
  - Dark/Light theme sync

- [~] **Unit Converter Widget** _(3×3 cells; open: smaller sizes)_

  - Quick common conversions
  - Length, Weight, Temperature
  - Favorite conversions
  - 2×1 or 2×2 size

- [ ] **Currency Converter Widget**
  - Real-time exchange rates (API integration)
  - Top 20 currencies
  - Auto-update daily
  - Offline cache

### Quick Access Panel

- [x] Bottom sheet with common calculators
- [x] Swipe-up gesture on the bottom bar; a button on wide screens
- [x] Recently used calculators
- [x] Favorites/Pinned calculators
- [x] Search functionality

---

## 📊 PHASE 4: ALGEBRA & NUMBER THEORY

### Priority: MEDIUM | Timeline: 2 weeks

### Algebraic Operations

- [x] **Percentage Calculator**

  - X is what % of Y
  - What is X% of Y
  - X is Y% of what
  - Percentage increase/decrease
  - Percentage change

- [x] **Fractions**

  - Add, subtract, multiply, divide
  - Simplify fractions
  - Mixed number conversions
  - Decimal to fraction
  - Fraction comparison

- [x] **Ratios & Proportions**

  - Simplify ratios
  - Divide quantity by ratio
  - Cross multiplication
  - Direct/Inverse proportion
  - Golden ratio calculator

- [x] **Average & Statistics**
  - Mean, Median, Mode
  - Range, Variance
  - Weighted average
  - Moving average
  - Percentile calculator

### Number Theory Tools

- [x] **GCD/LCM Calculator**

  - Greatest Common Divisor
  - Least Common Multiple
  - Multiple numbers support
  - Step-by-step solution

- [x] **Prime Number Tools**

  - Prime checker
  - Prime factorization
  - List primes in range
  - Nth prime finder
  - Twin primes

- [x] **Number Properties**
  - Even/Odd checker
  - Perfect square/cube
  - Fibonacci checker
  - Armstrong number
  - Palindrome checker

### Combinatorics (Extended)

- [x] **Permutations**

  - nPr calculator
  - Circular permutations
  - Permutations with repetition
  - Derangements

- [x] **Combinations**

  - nCr calculator
  - Multiset combinations
  - Stars and bars

- [x] **Factorial Tools**
  - n! calculator (large numbers)
  - Double factorial (n!!)
  - Stirling's approximation

---

## 🎲 PHASE 5: RANDOM GENERATORS

### Priority: MEDIUM | Timeline: 1 week

### Number Generators

- [x] **Random Number**

  - Integer range (min-max)
  - Decimal precision
  - Multiple numbers
  - No duplicates option
  - Cryptographically secure option

- [x] **Dice Roller**

  - Standard dice (d4, d6, d8, d10, d12, d20)
  - Multiple dice
  - Custom sides
  - Sum/Individual results
  - Dice notation (3d6, 2d20+5)

- [x] **Lottery Numbers**

  - Powerball
  - Mega Millions
  - Custom lottery format
  - Quick picks

- [~] **Coin Flip** _(open: statistics over several runs)_
  - Heads/Tails
  - Multiple flips
  - Statistics tracker

### Text/Password Generators

- [~] **Password Generator**

  - Length selector (4-128)
  - Character sets (A-Z, a-z, 0-9, symbols)
  - Exclude ambiguous (0, O, l, 1)
  - Multiple passwords
  - Strength indicator
  - Pronounceable passwords

- [x] **Random String**

  - Alphanumeric
  - Hex string
  - Base64
  - Custom alphabet

- [x] **Text Randomizer**

  - Shuffle words
  - Shuffle letters
  - Random line picker
  - Lorem ipsum generator

- [~] **UUID/GUID Generator** _(open: sharing)_
  - Version 4 (random)
  - Bulk generation
  - Copy/Share

### Color Generator

- [x] Random hex colors
- [x] Random RGB/HSL
- [x] Color palette generator
- [x] Gradient generator

---

## 💰 PHASE 6: FINANCE CALCULATORS

### Priority: HIGH | Timeline: 2-3 weeks

### Currency & Shopping

- [~] **Currency Converter** _(offline: the user enters the rate)_

  - 150+ currencies
  - Live exchange rates
  - Offline mode (cached rates)
  - Historical rates
  - Currency trends graph
  - Favorite currencies
  - Widget integration

- [~] **Sales Tax Calculator** _(open: saved presets)_

  - Calculate tax from price
  - Remove tax from total
  - Multi-jurisdiction tax
  - Custom tax rates
  - Save tax presets

- [~] **Discount Calculator** _(open: comparing discounts)_

  - Percentage off
  - Multiple discounts
  - Final price calculator
  - Savings amount
  - Compare discounts

- [~] **Tip Calculator** _(open: service quality presets)_

  - Percentage tips (10%, 15%, 18%, 20%, custom)
  - Split bill
  - Round up/down options
  - Per person calculation
  - Service quality presets

- [~] **Unit Price Comparison** _(open: mixed units, bulk discounts)_
  - Price per unit
  - Best value finder
  - Different units (oz, lb, g, kg)
  - Bulk discount analyzer

### Loans & Interest

- [~] **Loan Calculator** _(open: comparison, APR)_

  - Monthly payment (PMT)
  - Total interest paid
  - Amortization schedule
  - Extra payment impact
  - Loan comparison
  - APR calculator

- [~] **Mortgage Calculator** _(open: rent or buy, refinancing, affordability)_

  - Principal & Interest
  - Include taxes & insurance
  - PMI calculator
  - Rent vs Buy comparison
  - Refinance calculator
  - Affordability calculator

- [x] **Interest Calculators**

  - Simple interest
  - Compound interest
  - Continuous compounding
  - APY calculator
  - Rule of 72
  - Doubling time

- [x] **Savings Calculator**
  - Future value
  - Required monthly deposit
  - Goal-based savings
  - Investment growth

### Investment Tools

- [x] **ROI Calculator**

  - Return on investment
  - Annualized return
  - Investment gain/loss
  - Break-even analysis

- [x] **Stock Calculator**

  - Profit/Loss
  - Average cost
  - Position sizing
  - Commission impact

- [~] **Retirement Calculator** _(open: retirement age, inflation)_
  - Required savings
  - Retirement age
  - Withdrawal strategy
  - Inflation adjustment

### Business Finance

- [~] **Markup/Margin Calculator** _(open: gross and net)_

  - Profit margin
  - Markup percentage
  - Break-even point
  - Gross vs Net

- [x] **Paycheck Calculator**
  - Gross to net
  - Hourly to salary
  - Overtime calculator
  - Tax withholding

---

## 🏃 PHASE 7: HEALTH & FITNESS

### Priority: MEDIUM | Timeline: 2 weeks

### Body Metrics

- [~] **BMI Calculator** _(open: visual indicator, age and gender)_

  - Weight & Height input
  - Metric/Imperial units
  - BMI categories
  - Visual indicator
  - Ideal weight range
  - Age/Gender adjustments

- [~] **Body Fat Calculator** _(open: YMCA, skinfold, categories)_

  - Navy method (neck, waist, hip)
  - YMCA method
  - Skinfold measurements
  - Body fat categories
  - Lean body mass

- [x] **BMR/TDEE Calculator**

  - Basal Metabolic Rate
  - Total Daily Energy Expenditure
  - Activity level multipliers
  - Macro calculator
  - Calorie goals

- [~] **Body Measurements** _(open: frame size, ideal measurements)_
  - Waist-to-hip ratio
  - Waist-to-height ratio
  - Body frame size
  - Ideal measurements

### Calorie & Nutrition

- [~] **Caloric Burn Calculator** _(open: list of activities)_

  - Exercise activities (50+ types)
  - Duration & intensity
  - MET values
  - Weight-based calculation
  - Total daily burn

- [x] **Calorie Deficit/Surplus**

  - Weight loss/gain calculator
  - Time to goal
  - Healthy rate limits
  - Macro split

- [~] **Macronutrient Calculator** _(open: more diets, such as Paleo)_

  - Protein/Carb/Fat grams
  - Percentage-based
  - Custom ratios
  - Popular diets (Keto, Paleo, etc.)

- [~] **Water Intake Calculator** _(open: reminders)_
  - Daily recommendation
  - Activity-based
  - Climate adjustment
  - Reminder calculator

### Fitness Planning

- [~] **One-Rep Max (1RM)** _(open: plates)_

  - Multiple formulas
  - Training percentages
  - Plate calculator

- [~] **Pace Calculator** _(open: split times)_

  - Running pace
  - Split times
  - Finish time predictor
  - Mile/Km conversion

- [~] **Heart Rate Zones** _(open: targets for goals)_

  - Max HR calculation
  - Zone 1-5 ranges
  - Target HR for goals
  - Karvonen formula

- [~] **Pregnancy Calculator** _(open: information for each week)_
  - Due date
  - Conception date
  - Week-by-week info
  - Trimester calculator

---

## 📅 PHASE 8: DATE & TIME CALCULATORS

### Priority: MEDIUM | Timeline: 1 week

### Date Calculations

- [~] **Date Difference** _(open: anniversaries)_

  - Days between dates
  - Years, months, weeks breakdown
  - Business days only
  - Age calculator
  - Relationship anniversary

- [x] **Date Addition/Subtraction**

  - Add/subtract days/months/years
  - Business days calculation
  - Exclude weekends/holidays
  - Due date calculator

- [x] **Day of Week**

  - Find day for any date
  - Historical dates
  - Future dates
  - Week number

- [~] **World Clock** _(standard time only; open: summer time, meeting planner)_
  - Multiple timezones
  - Time conversion
  - Meeting planner
  - Daylight saving awareness

### Time Calculations

- [~] **Time Duration** _(open: timesheet)_

  - Between two times
  - Hours:Minutes:Seconds
  - Decimal hours
  - Timesheet calculator

- [x] **Time Addition/Subtraction**

  - Add/subtract time
  - Shift calculator
  - Break time deduction

- [~] **Stopwatch & Timer** _(open: several timers, alarm in the background)_
  - Lap times
  - Split times
  - Countdown timer
  - Multiple timers

### Specialized

- [~] **Work Hours Calculator** _(open: shift differential)_

  - Weekly hours
  - Overtime calculation
  - Punch card calculator
  - Shift differential

- [x] **Deadline Calculator**

  - Project timeline
  - Working days to deadline
  - Milestone planner

- [~] **Holiday Calculator** _(US federal only; open: custom and religious)_
  - Next holiday
  - Holiday list
  - Custom holidays
  - Religious calendars

---

## ⚙️ PHASE 9: SETTINGS & CONFIGURATION

### Priority: HIGH | Timeline: 1 week

### Core Settings Page

- [~] **Theme Settings** _(open: import and export)_

  - Dark/Light mode selector
  - Theme browser with preview
  - Custom theme creator
  - Theme import/export

- [x] **Calculator Preferences**

  - Default angle mode (RAD/DEG)
  - Default base mode (DEC/HEX/BIN/OCT)
  - Decimal precision
  - Thousand separator
  - Scientific notation threshold
  - Auto-close parentheses

- [~] **Page Management** _(open: groups)_

  - Toggle pages on/off
  - Reorder navigation tabs
  - Hide unused calculators
  - Favorites/Pinned pages
  - Custom page groups

- [~] **Memory Management** _(open: clearing cached data)_

  - Clear all memory (A-F, X-Z, M)
  - Clear calculation history
  - Clear cached data
  - Export memory variables
  - Import memory variables

- [~] **Data & Privacy** _(open: cloud backup)_
  - Clear all app data
  - Export all settings
  - Import settings
  - Backup to cloud
  - Privacy policy
  - Open-source licenses

### Customization

- [x] **Display Settings**

  - Font size
  - Button size
  - Haptic feedback
  - Sound effects
  - Animation speed

- [x] **Input Settings**

  - Vibration on press
  - Key click sound
  - Swipe gestures
  - Long-press actions

- [x] **Unit Preferences**
  - Default unit system (Metric/Imperial)
  - Temperature preference
  - Currency preference
  - Favorite conversions

### Advanced

- [x] **Developer Options**

  - Debug mode
  - Show calculation steps
  - Expression tree view
  - Performance metrics
  - Error logging

- [~] **Accessibility** _(open: voice input)_
  - Screen reader support
  - Large text mode
  - High contrast
  - Color blind modes
  - Voice input

---

## 🎨 PHASE 10: POLISH & OPTIMIZATION

### Priority: MEDIUM | Timeline: Ongoing

### UI/UX Improvements

- [ ] **Onboarding**

  - Welcome screens
  - Feature highlights
  - Tutorial mode
  - Guided tour

- [~] **Help & Documentation** _(a guide exists; open: help and formulas for each tool, tutorials)_

  - In-app help for each calculator
  - Formula explanations
  - Example calculations
  - Tips & tricks
  - Video tutorials

- [~] **Search Functionality** _(Quick Access searches pages and tools; open: recent and suggested searches)_

  - Global search
  - Search all calculators
  - Recent searches
  - Suggested searches

- [~] **History** _(search and copy for the calculator; open: other pages, deleting single entries, favorites)_
  - Calculation history (all pages)
  - History search/filter
  - Export history
  - Clear selective history
  - Favorite calculations

### Performance

- [ ] **Optimization**

  - Lazy loading pages
  - Cache management
  - Memory optimization
  - Battery optimization
  - Startup time reduction

- [~] **Offline Mode** _(works offline; open: cached currency rates)_
  - Full offline functionality
  - Cache currency rates
  - Offline help docs
  - Sync when online

### Quality Assurance

- [~] **Testing**

  - Unit tests (all calculators)
  - Widget tests (UI)
  - Integration tests
  - Performance benchmarks
  - Accessibility audit

- [ ] **Bug Fixes**
  - Fix root symbol parsing
  - Complex number display
  - Matrix overflow handling
  - Theme persistence issues
  - Navigation bugs

### Platform-Specific

- [ ] **Android**

  - Material You theming
  - Adaptive icons
  - Shortcuts
  - Share functionality

- [ ] **iOS**

  - iOS design guidelines
  - Haptics
  - Shortcuts app integration
  - Siri shortcuts

- [ ] **Web**

  - Responsive design
  - PWA support
  - Keyboard shortcuts
  - SEO optimization

- [ ] **Desktop**
  - Native menus
  - Keyboard navigation
  - Window management
  - System tray icon

---

## 🚀 PHASE 11: ADVANCED FEATURES

### Priority: LOW | Timeline: Future

### Scientific Extensions

- [~] **Calculus Tools** _(open: limits, convergence tests)_

  - Numerical integration (Simpson's, Trapezoidal)
  - Numerical differentiation
  - Limit calculator
  - Series calculator (convergence tests)

- [~] **Linear Algebra** _(open: LU and QR decomposition)_

  - Matrix rank
  - Eigenvalues/Eigenvectors
  - Matrix inverse (larger matrices)
  - LU decomposition
  - QR decomposition

- [~] **Graph Plotter** _(two functions, zoom, roots, intersections; open: more functions, image export)_
  - 2D function plotting
  - Multiple functions
  - Zoom/Pan
  - Find roots/intersections
  - Export as image

### Programming Tools

- [~] **Bitwise Operations** _(open: changing single bits)_

  - AND, OR, XOR, NOT
  - Bit shifts
  - Bit manipulation
  - Binary visualization

- [~] **Boolean Algebra** _(truth tables; open: expressions, Karnaugh maps)_

  - Truth tables
  - Logic gate simulator
  - Boolean expression simplification
  - Karnaugh maps

- [~] **ASCII/Unicode** _(open: emoji names)_
  - Character code lookup
  - Text encoding converter
  - Emoji info

### Engineering

- [~] **Electrical Engineering** _(Ohm's law, power, RC; open: color code, RL, wire gauge)_

  - Ohm's law calculator
  - Resistor color code
  - RC/RL circuit calculator
  - Power calculations
  - Wire gauge calculator

- [~] **Mechanical Engineering** _(gears, stress; open: belts, strain, beams)_

  - Gear ratio calculator
  - Belt/pulley calculator
  - Stress/Strain
  - Beam calculator

- [~] **Chemistry Tools** _(molarity, pH, ideal gas; open: molar mass)_
  - Molar mass calculator
  - Molarity calculator
  - pH calculator
  - Gas laws

### Specialized

- [~] **Music Theory** _(tempo, notes, intervals; open: chords)_

  - BPM calculator
  - Note frequency
  - Interval calculator
  - Chord finder

- [~] **Photography** _(depth of field, print size; open: exposure)_
  - Depth of field
  - Exposure calculator
  - Print size calculator
  - Megapixel calculator

---

## 📦 PHASE 12: RELEASE & DISTRIBUTION

### Priority: HIGH | Timeline: 2 weeks

### Pre-Release

- [~] **Code Quality** _(reviewed; open: profiling on devices, security audit)_

  - Code review
  - Refactoring
  - Documentation
  - Performance profiling
  - Security audit

- [ ] **Testing**
  - Beta testing program
  - User feedback collection
  - Bug triage
  - Crash analytics setup

### App Store Preparation

- [ ] **Android (Google Play)**

  - App signing
  - Store listing
  - Screenshots (6-8)
  - Promotional graphics
  - Privacy policy
  - Beta track

- [ ] **iOS (App Store)**

  - App signing
  - Store listing
  - Screenshots
  - App preview video
  - TestFlight beta
  - App review preparation

- [ ] **Web**

  - Domain registration
  - Hosting setup
  - PWA manifest
  - Service worker
  - SEO optimization

- [ ] **Desktop**
  - Windows installer
  - macOS DMG
  - Linux packages (snap, flatpak, AppImage)

### Marketing

- [ ] **Website**

  - Landing page
  - Feature showcase
  - Download links
  - Documentation
  - Blog/News

- [ ] **Social Media**

  - GitHub repository
  - Twitter/X account
  - Reddit community
  - Discord server

- [ ] **Promotion**
  - Press release
  - App review requests
  - Product Hunt launch
  - Hacker News post

### Post-Launch

- [ ] **Support**

  - Email support
  - FAQ page
  - Issue tracker
  - Feature requests
  - Community forums

- [ ] **Analytics**

  - Usage tracking (privacy-respecting)
  - Crash reporting
  - Feature usage metrics
  - A/B testing framework

- [ ] **Updates**
  - Regular bug fixes
  - Feature additions
  - Performance improvements
  - Security patches

---

## 🎯 WHAT IS NEXT

1. Release key for the stores (`make keystore`)
2. Live currency rates, with a cache for offline use
3. Onboarding, and help for each tool
4. Test the unit converter widget on real devices
5. The open parts of the items marked `[~]`

---

## 🐛 KNOWN BUGS TO FIX

### Critical

- [x] Root symbol (√) parsing not working correctly
- [x] Complex number display formatting

### High Priority

- [x] Matrix overflow on large determinants
- [x] ShaderMask performance on Android _(ShaderMask is no longer used)_
- [x] Memory leak in table generator _(page rewritten)_

### Medium Priority

- [x] Scientific notation inconsistency
- [x] Angle mode not saving in some cases
- [x] Vector cross product edge cases
- [x] Base-N display formatting

### Low Priority

- [x] Button text overflow on small screens
- [ ] Minor UI alignment issues

---

## 💡 FEATURE REQUESTS (Community)

Track user-requested features here as they come in.

---

## 📝 NOTES

- Keep all features **100% free**
- No ads, ever
- No data collection beyond crash reports
- Open-source on GitHub
- Community-driven development
- Regular updates (monthly release cycle)
- Comprehensive documentation
- Multi-language support (future)
