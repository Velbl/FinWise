# Loan Export Feature - Troubleshooting Guide

## Features Implemented

The loan calculator can now export detailed amortization plans to Google Drive:
- **Excel (.xlsx)** - Comprehensive spreadsheet with multiple sheets and complete monthly amortization details

## Prerequisites

### 1. Google Account Permissions
The app requires the following Google API scopes:
- `email` - For user identification
- `https://www.googleapis.com/auth/spreadsheets` - For Google Sheets integration
- `https://www.googleapis.com/auth/drive.file` - **For creating files in Google Drive**

**IMPORTANT**: If you were already signed in before this update, you need to:
1. Sign out of the app completely
2. Sign back in to grant the new Drive permission
3. The app will request additional permission for Google Drive file creation

### 2. Authentication Check
Before exporting:
- Ensure you're signed in with your Google account
- Check that the home screen shows your Google profile
- If authentication fails, the export will show an error message

## How to Use

1. **Calculate a Loan**:
   - Fill in all loan parameters (apartment price, down payment, interest rate, term)
   - Optionally add extra payments or early payments
   - Click "Calculate" button

2. **Export to Excel**:
   - After calculation completes, the "Export to Excel" button appears
   - Click the export button
   - Enter a custom filename or keep the default (Loan_Analysis_YYYY-MM-DD_HH-mm-ss)
   - Click "Export" to proceed or "Cancel" to abort

3. **Export Process**:
   - The button will show "Exporting..." with a spinner
   - Wait for the success message: "Excel file exported successfully: [filename]"
   - The file is automatically uploaded to your Google Drive

4. **Find Your Files**:
   - Open Google Drive (drive.google.com)
   - Look for folder named "Loan Offers" in your root directory
   - Files are named with your custom name or default: `Loan_Analysis_YYYY-MM-DD_HH-mm-ss.xlsx`

## Debugging

### Enable Debug Logging
The app now includes comprehensive debug logging. To view logs:

**Android (using adb):**
```bash
# Connect device and run:
adb logcat | grep -E "DEBUG:|ERROR:|SUCCESS:"
```

**During export, you should see:**
```
DEBUG: Starting Excel export...
DEBUG: Creating export service...
DEBUG: Generating Excel file: Loan_Analysis_2025-11-28_14-30-45.xlsx
DEBUG: Excel generated successfully (X bytes)
DEBUG: Uploading to Google Drive...
DEBUG: Getting authenticated client...
DEBUG: Creating Drive API instance...
DEBUG: Searching for existing Loan Offers folder...
DEBUG: Found existing folder: [folder_id] OR Creating new Loan Offers folder...
DEBUG: Folder ID: [folder_id]
DEBUG: Creating file metadata...
DEBUG: Starting upload...
SUCCESS: Excel file uploaded: [file_id]
DEBUG: Upload complete, file ID: [file_id]
```

### Common Issues and Solutions

#### Issue 1: "Not authenticated" error
**Symptoms**: Error message saying "Not authenticated. Please sign in first."

**Solution**:
1. Go to app home screen
2. Click profile icon or menu
3. Sign out completely
4. Sign in again
5. When prompted, grant all requested permissions
6. Try export again

#### Issue 2: Permission Denied
**Symptoms**: Error mentioning "insufficient permissions" or "access denied"

**Solution**:
1. The app needs `drive.file` scope (not `drive.readonly`)
2. Revoke app permissions in Google Account settings:
   - Go to https://myaccount.google.com/permissions
   - Find "FinWise" app
   - Remove access
3. Sign in again in the app to grant fresh permissions

#### Issue 3: Export button stays disabled
**Symptoms**: Button shows "Exporting..." and never completes

**Possible causes**:
- Network connectivity issues
- Google Drive API timeout
- Large file size

**Solution**:
1. Check internet connection
2. Wait up to 30 seconds for upload
3. If still stuck, close and reopen the calculator page
4. Try again with simpler loan (fewer payments)

#### Issue 4: File not appearing in Drive
**Symptoms**: Success message shown but file not in Drive

**Solution**:
1. Refresh Google Drive web interface
2. Search for "Loan Offers" folder
3. Check "Recent" files in Drive
4. File might be in "My Drive" root temporarily
5. Wait 1-2 minutes for Drive to sync

#### Issue 5: Excel generation fails
**Symptoms**: Error during file generation (before upload)

**Check logs for**:
- "Error generating Excel"
- Stack traces mentioning excel package

**Solution**:
1. Ensure all loan parameters are valid numbers
2. Try with standard loan first (no extra payments)
3. If persists, restart the app

## File Contents

### Excel File Structure

1. **Loan Analysis Sheet** (Main sheet):
   - Loan parameters summary
   - Strategy comparison table (Standard, Reduce Term, Reduce Payment)
   - Key metrics and savings
   - **📊 Chart Data Tables** (ready to convert to charts):
     - **Balance Over Time**: 3-line comparison (Standard, Reduce Term, Reduce Payment)
     - **Savings Comparison**: Bar chart data showing time & interest saved
     - **Payment Comparison**: Column chart data comparing monthly payments

2. **Standard Plan Sheet**:
   - Month-by-month amortization table
   - Columns: Month, Payment, Principal, Interest, Extra, One-Time, **Total** (bolded), Balance
   - **📊 Chart Data**: Payment Breakdown (stacked column chart showing payment composition)

3. **Reduce Term Plan Sheet** (if extra payments configured):
   - Same structure as Standard
   - Shows impact of extra payments on term length
   - **📊 Chart Data**: Payment Breakdown for this strategy

4. **Reduce Payment Plan Sheet** (if extra payments configured):
   - Shows how early payments reduce monthly payment amount
   - Same column structure with Total column
   - **📊 Chart Data**: Payment Breakdown for this strategy

### How to Create Charts in Excel (2 clicks!)

Each chart data table has a **green header** with instructions:

1. **Select the data** (including headers) under any 📊 CHART DATA section
2. Go to Excel's **Insert** tab → Click recommended chart type:
   - **Balance Over Time** → Line Chart
   - **Savings Comparison** → Bar Chart (horizontal)
   - **Payment Comparison** → Clustered Column Chart
   - **Payment Breakdown** → Stacked Column Chart
3. Excel will instantly create the chart!

**Pro tip**: All data is properly formatted with numeric values, so Excel will automatically recognize series and axes correctly.

## Technical Details

### File Naming Convention
```
Custom_Name.xlsx or Loan_Analysis_YYYY-MM-DD_HH-mm-ss.xlsx
```
Example: `Loan_Analysis_2025-11-28_14-30-45.xlsx` or `My_Home_Loan.xlsx`

### Drive Folder
- Name: "Loan Offers"
- Location: Root of your Google Drive
- Created automatically on first export
- Reused for subsequent exports

### File Sizes
- Excel: Typically 10-50 KB (depending on loan term)

### Upload Timeout
- Default: 30 seconds
- For very long loans (40+ years), upload may take longer

## Support

If you encounter issues not covered here:

1. **Check Flutter logs**:
   ```bash
   flutter logs
   ```

2. **Clear app data**:
   - Settings > Apps > FinWise > Storage > Clear Data
   - Sign in again

3. **Reinstall app**:
   - Uninstall completely
   - Reinstall fresh version
   - Sign in with Google

4. **File a bug report** with:
   - Complete error message
   - Loan parameters used
   - Debug logs from export attempt
   - Android version and device model

## Privacy & Security

- Files are uploaded to YOUR Google Drive
- Only you can access your exported files
- App uses minimum necessary Drive permissions (`drive.file`)
- No data is stored on external servers
- Files can be deleted from Drive at any time
