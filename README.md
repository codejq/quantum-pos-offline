# Quantum POS: free offline point of sale

A free point of sale (POS) app for small shops, for Android and Windows. It runs fully offline: every sale, product and customer stays in a database on the phone, tablet or PC.

**Download:** [Google Play](https://play.google.com/store/apps/details?id=com.quantumbilling.pos) · [Windows installer](https://github.com/codejq/quantum-pos-offline/releases/latest/download/quantum-pos-setup.exe) · [Windows zip, no install](https://github.com/codejq/quantum-pos-offline/releases/latest/download/quantum-pos-windows.zip) · [Website](https://codejq.github.io/quantum-pos-offline/)

**Languages:** English, العربية (right-to-left), Español, Français, Italiano and 中文.

## Features

- **Selling**
  - Product grid with categories and search.
  - Barcode input from the camera or a USB/Bluetooth scanner.
  - A short sound when an item is added, and a scanner beep when a barcode finds a product. Both can be turned off in Settings.
  - Change a line's quantity or price.
  - Invoice discount as an amount or a percent, with a maximum-discount setting.
  - Service charge as a percent of the invoice, with a default in Settings.
  - Payment by cash, card, transfer or on credit, with change shown.
- **Tax**
  - No tax, prices including tax, or tax added to prices, at any rate.
  - **Saudi Arabia:** "Simplified Tax Invoice" receipts carry the ZATCA QR code.
  - **ZATCA Phase 2 (Fatoora):** connect the device to the sandbox, simulation or production portal with an OTP. Each sale is signed on the device as it is saved, and the receipt prints the signed QR, even offline. Invoices are reported from the invoice screen, in one batch from Settings, or automatically after each sale (off by default). Voiding a signed sale issues a credit note.
- **Receipts**
  - PDF sized for 80 mm, 58 mm or A4 paper, with your logo at the top.
  - A full A4 invoice: store and customer details, an items table, totals and the ZATCA QR. Print it, or send it instead of the receipt (choose A4 in the Send sheet).
  - Print through any Android print service, or share the PDF.
  - Optional automatic printing after each sale.
  - Send the PDF through WhatsApp, Gmail or any installed app.
  - Open the customer's WhatsApp chat with an invoice summary.
  - Email the PDF directly over SMTP (Gmail or Outlook with an app password, or any server). The password is kept in Android's encrypted storage.
- **Products and stock**
  - Cost and sale price, stock tracking and low-stock alerts.
  - Purchases update stock and cost.
  - Voiding an invoice returns its items to stock.
- **Customers and suppliers**
  - Balances, payments and account statements.
- **Expenses and reports:** a Reports page with one icon per report, each for any period and with PDF export:
  - Financial summary: sales, tax, cost of goods sold, gross and net profit, with a sales chart.
  - Sales (by day or month, payment method and customer, voided invoices), profit by product with margins, and a tax (VAT) report.
  - Expenses by category, purchases by supplier, customer and supplier balances, inventory valuation and low stock, and staff commissions.
- **Backup and restore** of the whole database to a single file.
- **Appointments and staff** (on by default; can be switched off in Settings)
  - Book appointments with a customer, time, duration, service and staff member; a warning when the staff member is already booked.
  - Send the booking confirmation by WhatsApp or email, and WhatsApp reminders; the wording is editable.
  - Choose who did each item (or the whole sale) at checkout; staff commission rates are saved with the sale.
  - Staff commissions report for a week, a month or any range, net of discount and tax, with PDF.
- **Web access:** open the whole app from a browser on a computer on the same Wi-Fi (address and PIN shown on the phone): sell, invoices (receipt or A4 invoice PDF, void, ZATCA send), appointments, staff and commissions, products with Excel (.xlsx or CSV) import and export, customers and suppliers with payments and statements, purchases, expenses, reports and the main settings, plus a backup download.

### Roadmap

- Excel (.xlsx) import and export for customers and invoices.
- Bluetooth and USB ESC/POS thermal printers, with a printer settings page.
- Egypt ETA e-receipt and e-invoice submission. This needs internet access and ETA credentials.
- Chinese glyphs in PDF receipts. This needs a bundled CJK font.

## Windows

- **Install:** `quantum-pos-setup.exe` installs for the current user, with no admin prompt, and adds a Start menu entry (and a desktop icon if ticked).
- **Data:** the database is in `%APPDATA%\QuantumPOS`, never in the program folder. Installing a newer version over an older one replaces only the program files. Uninstalling asks before it deletes the data, and No is the default. A silent uninstall never deletes it.
- **Updates:** a few seconds after it starts, the app checks the latest GitHub release and offers the new version. It downloads the setup, closes, updates and opens again. Settings also has **Check for updates**.
- **Barcodes:** a USB scanner types into the search box and presses Enter. The camera scanner is Android only.
- **Invoices:** **Save PDF** saves the receipt or A4 invoice where you choose and opens it.
- `QUANTUM_POS_DB` set to a file path makes the app use that database file instead.

## License

[PolyForm Shield 1.0.0](LICENSE), Copyright (c) 2026 Quantum Billing, LLC.

Bundled fonts are under the SIL Open Font License: [Cairo](assets/fonts/Cairo-OFL.txt) for body text and [Lalezar](assets/fonts/Lalezar-OFL.txt) for Arabic headings.

You can use the app for free, including to run a shop or business. You may not sell it, or use its code to provide a product that competes with it.

The source is published for transparency, so it is *source-available*. It is not "open source" in the OSI sense.

## Building

No local Flutter install is needed. The GitHub Actions workflows handle it:

- [`.github/workflows/android.yml`](.github/workflows/android.yml) runs `flutter create` to generate the standard platform files, builds the APK and AAB and uploads them as artifacts. When you run it by hand with **emulator** ticked, it also starts the app on an Android emulator and saves screenshots. A `v*` tag publishes to Google Play production when the Play key is set.
- [`.github/workflows/windows.yml`](.github/workflows/windows.yml) builds the Windows app, the zip and the Inno Setup installer ([`installer/quantum-pos.iss`](installer/quantum-pos.iss)). It then installs an older version, lets the app make its database, upgrades and uninstalls, and fails if the data changed.

### Releasing

1. Set `version:` in `pubspec.yaml` (for example `1.7.0`) and push to `main`.
2. On GitHub, open **Releases**, then **Draft a new release**, create the tag `v1.7.0` (it must match `pubspec.yaml`) and publish.
3. The Windows workflow attaches `quantum-pos-setup.exe` and `quantum-pos-windows.zip` to the release. The website's download buttons and the app's update check use `releases/latest`, so they pick it up. The tag also makes the Android workflow publish to Google Play.

The website is in `docs/` and is served by GitHub Pages from the `main` branch, `/docs` folder.

To build locally instead (use `--platforms windows` for Windows):

```sh
flutter create --org com.quantumbilling --project-name quantum_pos --platforms android .
flutter pub get
flutter run
```

Only the files we customise under `android/` are committed. These are `app/build.gradle.kts` and the translated app names in `res/values*/strings.xml`.
