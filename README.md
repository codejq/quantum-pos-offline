# Quantum POS: free offline point of sale

A free Android point of sale (POS) app for small shops. It runs fully offline: every sale, product and customer stays in a database on the phone or tablet.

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

## License

[PolyForm Shield 1.0.0](LICENSE), Copyright (c) 2026 Quantum Billing, LLC.

Bundled fonts are under the SIL Open Font License: [Cairo](assets/fonts/Cairo-OFL.txt) for body text and [Lalezar](assets/fonts/Lalezar-OFL.txt) for Arabic headings.

You can use the app for free, including to run a shop or business. You may not sell it, or use its code to provide a product that competes with it.

The source is published for transparency, so it is *source-available*. It is not "open source" in the OSI sense.

## Building

No local Flutter install is needed. The GitHub Actions workflow [`.github/workflows/android.yml`](.github/workflows/android.yml) handles it:

1. It runs `flutter create` to generate the standard platform files.
2. It builds the APK and AAB and uploads them as artifacts.
3. When you run it by hand with **emulator** ticked, it also starts the app on an Android emulator and saves screenshots.

To build locally instead:

```sh
flutter create --org com.quantumbilling --project-name quantum_pos --platforms android .
flutter pub get
flutter run
```

Only the files we customise under `android/` are committed. These are `app/build.gradle.kts` and the translated app names in `res/values*/strings.xml`.
