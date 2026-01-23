# Goals Diagnostic Guide

## Expected Excel Structure

Your Goals sheet should be in the **Plan** tab with this structure:

```
Row 1:  Goals                              <-- Section header
Row 2:  Name:  Target price:  Target date:  Months until target:  Monthly savings:  Amount saved:  Completed:
Row 3:  Goal1  5000           12/2025       11                    500               1000           20%
Row 4:  Goal2  10000          06/2026       17                    600               2400           24%
...
```

## How to Check Console Output

### Option 1: Flutter DevTools
1. Run: `flutter run -d chrome`
2. When app opens, press 'w' in terminal to open DevTools
3. Click "Logging" tab
4. Look for messages containing "Goals", "Fetched", "Found", or "Parsed"

### Option 2: Terminal Output
1. Run: `flutter run -d chrome --verbose 2>&1 | tee goals_log.txt`
2. Navigate to Goals page in the app
3. Press Ctrl+C to stop
4. Open `goals_log.txt` and search for "Goal"

### Option 3: Browser Console
1. Run: `flutter run -d chrome`
2. In Chrome, press F12 to open DevTools
3. Click "Console" tab
4. Look for print statements containing "Goals"

## What to Look For

You should see these messages in order:

```
GoalsPage: Starting to fetch goals...
Found Goals header at row X
Reading goals starting from row Y
Parsed goal from row Z: GoalName, Target: 5000, Saved: 1000, Monthly: 500
Fetched N goals: [Goal1, Goal2, ...]
GoalsPage: Received N goals from service
```

## Common Issues

### Issue 1: "Goals section not found"
**Problem:** The word "Goals" is not in column A of your Plan sheet
**Fix:** Add "Goals" as a section header in your Plan sheet

### Issue 2: "Fetched 0 goals: []"
**Problem:** Found the Goals header but no data rows below it
**Possible causes:**
- Row after "Goals" contains column headers (expected)
- Row after column headers is empty or has wrong format
- Data starts at wrong row

**Fix:** Check that:
- Row 1: "Goals" (section header)
- Row 2: "Name:" "Target price:" etc. (column headers)
- Row 3+: Your actual goal data

### Issue 3: "Skipping row X: insufficient columns"
**Problem:** Goal row has less than 3 columns of data
**Fix:** Ensure each goal has at least Name, Target price, and Target date

### Issue 4: "Goals list is empty - check Excel sheet for data"
**Problem:** Data reading logic found 0 goals
**Fix:** Check the console for "Skipping row" or "Parsed goal" messages to see what's happening

## Manual Check

To verify your Excel structure manually:
1. Open your FinWise spreadsheet
2. Go to "Plan" tab
3. Find the row with "Goals" in column A
4. Note the row number (let's say row 10)
5. Row 11 should have column headers (Name:, Target price:, etc.)
6. Row 12+ should have your goal data

## Still Not Working?

Share the console output containing these strings:
- "Found Goals header"
- "Reading goals starting"
- "Parsed goal" or "Skipping row"
- "Fetched X goals"
- "GoalsPage: Received"
