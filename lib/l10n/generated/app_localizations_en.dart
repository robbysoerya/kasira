// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Kasira';

  @override
  String get navCashier => 'Cashier';

  @override
  String get navProducts => 'Products';

  @override
  String get navCategories => 'Categories';

  @override
  String get navHistory => 'History';

  @override
  String get navDebts => 'Debts';

  @override
  String get navSettings => 'Settings';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonSaving => 'Saving...';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonConfirmDelete => 'Yes, Delete';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonDuplicate => 'Duplicate';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonClose => 'Close';

  @override
  String get commonDone => 'Done';

  @override
  String get commonReset => 'Reset';

  @override
  String get commonRefresh => 'Refresh';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonUndo => 'Undo';

  @override
  String get commonSearch => 'Search...';

  @override
  String get commonAll => 'All';

  @override
  String get commonLoading => 'Processing...';

  @override
  String get commonNoCategory => '— No Category —';

  @override
  String get commonActionCannotBeUndone => 'This action cannot be undone.';

  @override
  String get commonRequiredField => 'Required';

  @override
  String get commonOfflineNotice =>
      'You are offline. Connect to the internet to continue.';

  @override
  String get authTitle => 'Welcome to Kasira';

  @override
  String get authSubtitle =>
      'Masuk sekali secara online untuk mengaktifkan backup cloud. Setelah masuk, kasir dapat berjalan 100% offline.';

  @override
  String get authSignInGoogle => 'Masuk dengan Google';

  @override
  String get authSignInHuawei => 'Masuk dengan HUAWEI ID';

  @override
  String authSignInFailed(String message) {
    return 'Gagal masuk: $message';
  }

  @override
  String get authSignOut => 'Keluar Akun';

  @override
  String get authSignOutConfirm =>
      'Keluar dari akun ini? Data transaksi lokal tetap tersimpan di perangkat.';

  @override
  String get authContinueOfflineDemo => 'Lanjutkan Tanpa Akun (Offline Lokal)';

  @override
  String get onboardingTitle => 'Pengaturan Awal Toko';

  @override
  String get onboardingSubtitle =>
      'Lengkapi profil toko Anda untuk header struk pembayaran.';

  @override
  String get onboardingBackupFoundTitle => 'Backup Cloud Ditemukan';

  @override
  String onboardingBackupFoundBody(String date) {
    return 'Ditemukan backup terakhir pada $date. Apakah Anda ingin memulihkan data toko Anda sekarang?';
  }

  @override
  String get onboardingRestoreNow => 'Pulihkan Sekarang';

  @override
  String get onboardingStartFresh => 'Mulai Baru';

  @override
  String get cashierScanBarcodeHint => 'Scan barcode...';

  @override
  String get cashierSearchProductHint => 'Cari produk...';

  @override
  String get cashierSearchCategoryHint => 'Search category...';

  @override
  String get cashierManualProduct => 'Produk Manual';

  @override
  String cashierShowingProducts(int count) {
    return 'Menampilkan $count produk';
  }

  @override
  String get cashierWholesale => 'Grosir';

  @override
  String get cashierCartTitle => 'Keranjang';

  @override
  String cashierCartItemCount(int count) {
    return '($count item)';
  }

  @override
  String cashierTotalUnits(int count) {
    return '$count pcs';
  }

  @override
  String get cashierCartEmpty => 'Tambah produk untuk mulai transaksi';

  @override
  String cashierOpenHeldCarts(int count) {
    return 'Open Held ($count)';
  }

  @override
  String get cashierAddProducts => 'Add Products';

  @override
  String cashierItemRemoved(String name) {
    return '$name removed';
  }

  @override
  String get cashierMaxStockReached => 'Max stock';

  @override
  String cashierMaxStockError(int max) {
    return 'Max available stock: $max';
  }

  @override
  String get cashierCustomBadge => 'Custom';

  @override
  String get cashierHoldCart => 'Tahan Transaksi';

  @override
  String get cashierHeldCartsTitle => 'Transaksi Tertahan';

  @override
  String get cashierHeldCartEmpty => 'Tidak ada transaksi tertahan';

  @override
  String get cashierHoldNoteHint => 'Contoh: Nama Pelanggan';

  @override
  String get cashierHoldNoteLabel => 'Catatan (Opsional)';

  @override
  String get cashierHoldDescription =>
      'Transaksi akan disimpan sementara sehingga Anda dapat melayani pelanggan lain.';

  @override
  String get cashierHoldSuccess => 'Transaksi berhasil ditahan';

  @override
  String get cashierResume => 'Lanjutkan';

  @override
  String get cashierResumeOverwriteWarning =>
      'Keranjang saat ini tidak kosong. Melanjutkan transaksi tertahan akan menggantikan keranjang saat ini.';

  @override
  String get cashierResumeConfirm => 'Tetap Lanjutkan';

  @override
  String get cashierTotal => 'Total';

  @override
  String get cashierPay => 'Bayar';

  @override
  String get cashierContinueToPayment => 'Continue to Payment';

  @override
  String get cashierOpen => 'Open';

  @override
  String get cashierResumeHeldHint => 'Tap to resume';

  @override
  String get cashierCash => 'Cash';

  @override
  String get cashierNoDownPayment => 'No DP';

  @override
  String get cashierEnterAmountHint => 'Enter amount or pick a bill';

  @override
  String get cashierTapToEnlargeQr => 'Tap QR to enlarge';

  @override
  String get cashierEditQuantityTitle => 'Edit Quantity';

  @override
  String get cashierChange => 'Kembalian';

  @override
  String get cashierShortage => 'Kurang';

  @override
  String get cashierExactCash => 'Uang Pas';

  @override
  String get cashierDebt => 'Hutang';

  @override
  String get cashierDebtZeroWarning =>
      'Down payment covers the full total. Use Cash or lower the DP amount.';

  @override
  String get cashierSwitchToCash => 'Switch to Cash';

  @override
  String get cashierQris => 'QRIS';

  @override
  String get cashierOutOfStock => 'Stok habis!';

  @override
  String cashierProductAdded(String name) {
    return '$name ditambahkan';
  }

  @override
  String cashierBarcodeNotRegistered(String code) {
    return 'Barcode tidak terdaftar: $code';
  }

  @override
  String get cashierRegisterNewProduct => 'Register Produk Baru';

  @override
  String get cashierPickProductTitle => 'Pilih Produk';

  @override
  String cashierDuplicateBarcodeInfo(String code, int count) {
    return 'Barcode $code ditemukan di $count produk';
  }

  @override
  String get cashierAddManualProductTitle => 'Tambah Produk Manual';

  @override
  String get cashierAddToCart => 'Tambah ke Keranjang';

  @override
  String get cashierSaveAndAdd => 'Simpan & Tambah';

  @override
  String get cashierConfirmPaymentTitle => 'Konfirmasi Pembayaran';

  @override
  String get cashierTotalPaid => 'Total Dibayar';

  @override
  String get cashierTotalPurchase => 'Total Belanja';

  @override
  String get cashierConfirmPaymentButton => 'Konfirmasi Pembayaran';

  @override
  String get cashierConfirmResetTitle => 'Konfirmasi Reset';

  @override
  String get cashierConfirmResetBody =>
      'Apakah Anda yakin ingin mengosongkan keranjang?';

  @override
  String get cashierConfirmResetButton => 'Ya, Kosongkan';

  @override
  String get cashierQrisPaymentTitle => 'Pembayaran QRIS';

  @override
  String get cashierQrisNoImage =>
      'Gambar QRIS belum diatur. Pergi ke Pengaturan untuk menambahkan gambar QRIS.';

  @override
  String get cashierQrisTotalLabel => 'Total yang harus dibayar';

  @override
  String get cashierQrisInstruction =>
      'Minta pelanggan scan QR di atas, lalu konfirmasi setelah pembayaran diterima.';

  @override
  String get cashierQrisConfirmButton => 'Pembayaran Diterima';

  @override
  String get cashierSelectCustomerDebtTitle => 'Pilih Pelanggan — Hutang';

  @override
  String get cashierConfirmDebtTitle => 'Konfirmasi Hutang';

  @override
  String get cashierRecordDebtFor => 'Catat Hutang Untuk';

  @override
  String get cashierDownPayment => 'Dibayar Awal (DP)';

  @override
  String get cashierTotalDebt => 'Total Hutang';

  @override
  String get cashierConfirmDebtButton => 'Ya, Catat Hutang';

  @override
  String get cashierTransactionSuccess => 'Transaksi berhasil!';

  @override
  String get cashierQrisSuccess => 'Pembayaran QRIS berhasil!';

  @override
  String cashierDebtRecorded(String customer) {
    return 'Hutang $customer dicatat!';
  }

  @override
  String get cashierViewCart => 'View Cart';

  @override
  String get cashierDecreaseQty => 'Decrease quantity';

  @override
  String get receiptTitle => 'Transaksi Berhasil';

  @override
  String get receiptTime => 'Waktu';

  @override
  String get receiptTransactionNumber => 'No. Transaksi';

  @override
  String get receiptMethod => 'Metode';

  @override
  String get receiptPaidFull => 'Lunas';

  @override
  String receiptRemainingDebt(String amount) {
    return 'Sisa $amount (Hutang)';
  }

  @override
  String get receiptPrint => 'Cetak';

  @override
  String get receiptReprint => 'Cetak Ulang';

  @override
  String get receiptShare => 'Share';

  @override
  String get receiptShareFailed => 'Failed to share receipt';

  @override
  String get receiptTxnIdCopied => 'Receipt number copied';

  @override
  String receiptShareCaption(String txnId, String storeName, String total) {
    return 'Receipt $txnId · $storeName · Total $total';
  }

  @override
  String get receiptPrintSuccess => 'Berhasil print!';

  @override
  String get receiptDefaultFooter => 'Terima kasih!';

  @override
  String get receiptDateLabel => 'Tanggal';

  @override
  String get receiptTimeLabel => 'Jam';

  @override
  String get receiptNumberLabel => 'No';

  @override
  String get receiptVoidTransaction => 'Void Transaction';

  @override
  String receiptVoidConfirmTitle(String txnId) {
    return 'Void Transaction $txnId?';
  }

  @override
  String get receiptVoidConfirmBody =>
      'This transaction will be removed from history and tracked item stock will be automatically restored.';

  @override
  String get receiptVoidConfirmDebtNote =>
      'Any linked debt and payment records for this transaction will also be removed.';

  @override
  String get receiptVoidConfirmButton => 'Yes, Void';

  @override
  String get receiptVoidFailed => 'Failed to void transaction';

  @override
  String get historyTransactionVoided => 'Transaction voided & stock restored';

  @override
  String get productsTitle => 'Produk';

  @override
  String get productsAddFirst => 'Tambah produk pertama';

  @override
  String get productsEmpty => 'Belum ada produk';

  @override
  String get productsNotFound => 'Produk tidak ditemukan';

  @override
  String get productsAddTitle => 'Tambah Produk';

  @override
  String get productsEditTitle => 'Edit Produk';

  @override
  String get productsDuplicateTitle => 'Duplikat Produk';

  @override
  String get productsNameLabel => 'Nama Produk';

  @override
  String get productsCategoryLabel => 'Kategori';

  @override
  String get productsBarcodeLabel => 'Barcode (opsional)';

  @override
  String get productsPriceLabel => 'Harga Jual (Rp)';

  @override
  String get productsWholesalePriceLabel => 'Harga Grosir (Rp)';

  @override
  String get productsTrackStockLabel => 'Aktifkan stok';

  @override
  String get productsInitialStockLabel => 'Stok Awal';

  @override
  String get productsLowStockThresholdLabel => 'Batas Stok Rendah';

  @override
  String get productsQuantityLabel => 'Kuantitas';

  @override
  String productsStockBadge(int stock) {
    return 'Stok: $stock';
  }

  @override
  String get productsNoStock => 'Tanpa Stok';

  @override
  String get productsOutOfStock => 'Habis';

  @override
  String get productsLowStock => 'Stok Rendah';

  @override
  String get productsSaved => 'Produk ditambahkan';

  @override
  String get productsUpdated => 'Produk diperbarui';

  @override
  String get productsDeleted => 'Produk dihapus';

  @override
  String get productsDeleteTitle => 'Hapus Produk';

  @override
  String productsDeleteConfirm(String name) {
    return 'Hapus produk \"$name\"?';
  }

  @override
  String get productsFilterAll => 'All';

  @override
  String get productsFilterLowStock => 'Low Stock';

  @override
  String get productsFilterOutOfStock => 'Out of Stock';

  @override
  String get productsFilterEmpty => 'No products match this filter';

  @override
  String get productsResetFilter => 'Reset Filter';

  @override
  String get productsRestockAction => 'Restock / Adjust';

  @override
  String get productsStockHistoryAction => 'Stock History';

  @override
  String get productsStockAdjustTitle => 'Restock & Stock Adjustment';

  @override
  String productsStockCurrent(int stock) {
    return 'Current stock: $stock';
  }

  @override
  String get productsStockModeIn => '+ Restock';

  @override
  String get productsStockModeOut => '- Deduct';

  @override
  String get productsStockModeSet => 'Set Exact';

  @override
  String get productsStockQtyInLabel => 'Quantity Added';

  @override
  String get productsStockQtyOutLabel => 'Quantity Removed';

  @override
  String get productsStockQtySetLabel => 'New Stock Count';

  @override
  String get productsStockPreviewLabel => 'Stock Change';

  @override
  String get productsStockNoteHint => 'e.g. Morning restock / Damaged';

  @override
  String get productsStockAdjustedSuccess => 'Stock updated';

  @override
  String get productsStockQtyInvalid => 'Enter a quantity greater than 0';

  @override
  String get productsStockAlreadyEmpty => 'Stock is already 0';

  @override
  String get productsStockHistoryTitle => 'Stock History';

  @override
  String get productsStockHistoryEmpty => 'No stock movements recorded yet';

  @override
  String get productsStockReasonSale => 'Sale';

  @override
  String get productsStockReasonRestock => 'Restock';

  @override
  String get productsStockReasonDeduct => 'Deduction';

  @override
  String get productsStockReasonOpname => 'Stock Count';

  @override
  String get productsStockReasonVoid => 'Voided Sale';

  @override
  String get productsStockReasonManual => 'Manual Adjustment';

  @override
  String get categoriesTitle => 'Kategori';

  @override
  String get categoriesEmpty => 'Belum ada kategori';

  @override
  String get categoriesNotFound => 'Category not found';

  @override
  String get categoriesAddFirst => 'Tambah kategori pertama';

  @override
  String get categoriesAddTitle => 'Tambah Kategori';

  @override
  String get categoriesEditTitle => 'Edit Kategori';

  @override
  String get categoriesNameLabel => 'Nama Kategori';

  @override
  String get categoriesNameHint => 'Contoh: Makanan';

  @override
  String get categoriesAdded => 'Kategori ditambahkan';

  @override
  String get categoriesUpdated => 'Kategori diperbarui';

  @override
  String get categoriesDeleted => 'Kategori dihapus';

  @override
  String categoriesDeleteBlocked(int count) {
    return 'Tidak bisa hapus: ada $count produk dalam kategori ini';
  }

  @override
  String get categoriesDeleteTitle => 'Hapus Kategori';

  @override
  String categoriesDeleteConfirm(String name) {
    return 'Hapus kategori \"$name\"?';
  }

  @override
  String get historyTitle => 'Riwayat Transaksi';

  @override
  String get historyRevenue => 'Total Pendapatan';

  @override
  String get historyRevenueToday => 'Total Pendapatan Hari Ini';

  @override
  String get historyRemainingDebt => 'Sisa Piutang';

  @override
  String get historyBestSeller => 'Produk Terlaris';

  @override
  String get historyLargestTransaction => 'Transaksi Terbesar';

  @override
  String get historyFilterAll => 'Semua';

  @override
  String get historyFilterPos => 'Kasir (POS)';

  @override
  String get historyFilterDebtPayment => 'Piutang';

  @override
  String get historyEmptyPeriod => 'Tidak ada transaksi pada periode ini';

  @override
  String get historyEmptyAll => 'Belum ada catatan';

  @override
  String get historyDebtSettlement => 'PELUNASAN PIUTANG';

  @override
  String historyDetailTitle(String txnId) {
    return 'Detail $txnId';
  }

  @override
  String get historySelectDateRange => 'Pilih Tanggal';

  @override
  String get historyPresetToday => 'Today';

  @override
  String get historyPreset7Days => '7 Days';

  @override
  String get historyPreset30Days => '30 Days';

  @override
  String get historyPresetAll => 'All Time';

  @override
  String get historyYesterday => 'Yesterday';

  @override
  String historyTransactionCount(int count) {
    return '$count transactions';
  }

  @override
  String historyItemCount(int count) {
    return '$count items';
  }

  @override
  String historySoldCount(int count) {
    return '$count sold';
  }

  @override
  String historyDpLabel(String amount) {
    return 'DP $amount';
  }

  @override
  String get historyDefaultCustomer => 'Customer';

  @override
  String get historyDebtSettlementBadge => 'Settlement';

  @override
  String get historyDebtPaymentDetailTitle => 'Payment Detail';

  @override
  String get historyPaymentNoteLabel => 'Note';

  @override
  String get historyShowAllEntries => 'Show All';

  @override
  String get historyViewAllPeriods => 'View All Periods';

  @override
  String get historyClosingButton => 'Summary';

  @override
  String get historyClosingTitle => 'Cashier Closing Summary';

  @override
  String get historyClosingExpectedCash => 'Expected Cash in Drawer';

  @override
  String get historyClosingExpectedCashHint =>
      'Cash sales + DP & debt collections';

  @override
  String get historyClosingPaymentBreakdown => 'Revenue Breakdown';

  @override
  String historyClosingCashSales(int count) {
    return 'Cash Sales (${count}x)';
  }

  @override
  String historyClosingQrisSales(int count) {
    return 'QRIS Payments (${count}x)';
  }

  @override
  String get historyClosingDebtPayments => 'DP & Debt Collections';

  @override
  String get historyClosingDebtSection => 'Receivables Summary';

  @override
  String historyClosingNewDebtSales(int count) {
    return 'Credit Sales (${count}x)';
  }

  @override
  String get historyClosingCashCheckTitle => 'Cash Drawer Check (Optional)';

  @override
  String get historyClosingActualCashLabel => 'Actual Cash Counted (Rp)';

  @override
  String get historyClosingVarianceMatch => 'Exact Match';

  @override
  String historyClosingVarianceOver(String amount) {
    return 'Over +$amount';
  }

  @override
  String historyClosingVarianceShort(String amount) {
    return 'Short -$amount';
  }

  @override
  String get historyClosingPeriodAll => 'All Periods';

  @override
  String get historyClosingShare => 'Share';

  @override
  String get historyClosingPrint => 'Print';

  @override
  String get debtsTitle => 'Piutang';

  @override
  String get debtsSearchCustomerHint => 'Cari nama / no HP...';

  @override
  String get debtsNoCustomers => 'Belum ada pelanggan';

  @override
  String get debtsCustomerNotFound => 'Pelanggan tidak ditemukan';

  @override
  String get debtsSelectCustomerPrompt =>
      'Pilih pelanggan untuk melihat detail hutang';

  @override
  String get debtsAddCustomer => 'Tambah Pelanggan';

  @override
  String get debtsNewCustomer => 'Pelanggan Baru';

  @override
  String get debtsCustomerNameLabel => 'Nama Pelanggan';

  @override
  String get debtsCustomerPhoneLabel => 'No. HP / WhatsApp';

  @override
  String get debtsCustomerAdded => 'Pelanggan ditambahkan';

  @override
  String get debtsCustomerNameExists => 'Nama pelanggan sudah digunakan';

  @override
  String get debtsAllPaid => 'Semua Lunas';

  @override
  String debtsRemainingChip(String amount) {
    return 'Sisa: $amount';
  }

  @override
  String get debtsPayAllButton => 'Bayar Hutang';

  @override
  String get debtsRemindButton => 'Remind';

  @override
  String get debtsReminderSheetTitle => 'Payment Reminder';

  @override
  String get debtsReminderSheetSubtitle =>
      'Preview the message before sharing via WhatsApp or any messaging app.';

  @override
  String get debtsReminderCopy => 'Copy Message';

  @override
  String get debtsReminderShare => 'Share';

  @override
  String get debtsReminderCopied => 'Reminder copied';

  @override
  String debtsReminderGreeting(String customerName) {
    return 'Hello $customerName,';
  }

  @override
  String debtsReminderIntro(String storeName) {
    return 'Here is a summary of your outstanding balance at $storeName:';
  }

  @override
  String debtsReminderTotalLine(String amount) {
    return 'Total Outstanding: $amount';
  }

  @override
  String debtsReminderMoreBills(int count) {
    return '...and $count more bills';
  }

  @override
  String get debtsReminderClosing => 'Thank you for your prompt attention.';

  @override
  String get debtsPaySingleButton => 'Terima Pembayaran';

  @override
  String get debtsPayTotalTitle => 'Bayar Piutang Total';

  @override
  String get debtsStatusPaid => 'Lunas';

  @override
  String get debtsStatusPartial => 'Sebagian';

  @override
  String get debtsStatusPending => 'Belum Bayar';

  @override
  String get debtsAgeToday => 'Hari ini';

  @override
  String get debtsAgeOneDay => '1 hari lalu';

  @override
  String debtsAgeDays(int days) {
    return '$days hari lalu';
  }

  @override
  String get debtsAlreadyPaid => 'Sudah Dibayar';

  @override
  String get debtsRemaining => 'Sisa Hutang';

  @override
  String get debtsPaymentAmountLabel => 'Nominal Pembayaran (Rp)';

  @override
  String get debtsNoteOptional => 'Catatan (opsional)';

  @override
  String get debtsFifoHint =>
      'Pembayaran akan dialokasikan otomatis ke hutang paling lama terlebih dahulu.';

  @override
  String get debtsConfirmPay => 'Konfirmasi Bayar';

  @override
  String get debtsFilterAll => 'All';

  @override
  String get debtsFilterActive => 'With Debt';

  @override
  String get debtsFilterPaid => 'Paid';

  @override
  String debtsDetailFilterUnpaid(int count) {
    return 'Unpaid ($count)';
  }

  @override
  String debtsDetailFilterPaid(int count) {
    return 'Paid ($count)';
  }

  @override
  String debtsBillCount(int count) {
    return '$count bills';
  }

  @override
  String debtsAgeShortDays(int days) {
    return '${days}d';
  }

  @override
  String get debtsPhoneCopied => 'Phone number copied';

  @override
  String debtsPaymentHistoryHeader(int count) {
    return 'Payment History ($count)';
  }

  @override
  String get debtsRemainingAfterPay => 'Remaining after payment';

  @override
  String get debtsWillBePaidOff => 'Paid off!';

  @override
  String get debtsClearFilter => 'Reset Filter';

  @override
  String get debtsPaidOffSuccess => 'Hutang lunas!';

  @override
  String get debtsPaymentRecorded => 'Pembayaran dicatat';

  @override
  String get debtsNoDebts => 'Belum ada hutang';

  @override
  String debtsTransactionLink(String txnId) {
    return 'Transaksi $txnId';
  }

  @override
  String debtsActiveCount(int count) {
    return '$count hutang aktif';
  }

  @override
  String get debtsAmountInvalid => 'Nominal harus lebih dari 0';

  @override
  String debtsAmountExceeds(String remaining) {
    return 'Melebihi sisa hutang ($remaining)';
  }

  @override
  String get settingsTitle => 'Pengaturan';

  @override
  String get settingsStoreGroupTitle => 'Store & Payment';

  @override
  String get settingsHardwareGroupTitle => 'Hardware & POS';

  @override
  String get settingsDataGroupTitle => 'Data Backup';

  @override
  String get settingsAccountSection => 'Akun Cloud';

  @override
  String get settingsStoreInfoSection => 'Informasi Toko';

  @override
  String get settingsStoreInfoHint =>
      'Tampil di bagian header struk pembayaran.';

  @override
  String get settingsStoreNameLabel => 'Nama Toko';

  @override
  String get settingsStoreAddressLabel => 'Alamat Toko';

  @override
  String get settingsStorePhoneLabel => 'Nomor Telepon / WhatsApp';

  @override
  String get settingsSaveStoreInfo => 'Simpan Informasi Toko';

  @override
  String get settingsStoreInfoSaved => 'Informasi toko disimpan';

  @override
  String get settingsReceiptFooterSection => 'Footer Struk';

  @override
  String get settingsReceiptFooterHint => 'Tampil di bagian bawah struk.';

  @override
  String get settingsReceiptFooterSaved => 'Footer struk disimpan';

  @override
  String get settingsReceiptPreviewLabel => 'Receipt Preview';

  @override
  String get settingsUseDefaultFooter => 'Use Default';

  @override
  String get settingsQrisSection => 'Gambar QRIS';

  @override
  String get settingsQrisHint =>
      'Pilih foto/gambar QRIS Anda. Disimpan di perangkat ini saja — tidak ikut backup.';

  @override
  String get settingsQrisUpload => 'Pilih Gambar';

  @override
  String get settingsQrisReplace => 'Ganti Gambar';

  @override
  String get settingsQrisActive => 'Active';

  @override
  String get settingsQrisNotSet => 'Not set';

  @override
  String get settingsQrisDeleteConfirmTitle => 'Delete QRIS Image?';

  @override
  String get settingsQrisDeleteConfirmBody =>
      'The QRIS image will no longer appear during QRIS checkout.';

  @override
  String get settingsQrisSaved => 'Gambar QRIS disimpan';

  @override
  String get settingsQrisDeleted => 'Gambar QRIS dihapus';

  @override
  String get settingsBarcodeSection => 'Pengaturan Barcode';

  @override
  String get settingsBarcodeHint =>
      'Tentukan perilaku saat barcode yang discan di Kasir belum terdaftar.';

  @override
  String get settingsBarcodePromptCreate => 'Tampilkan form tambah produk';

  @override
  String get settingsBarcodeReject => 'Tolak & tampilkan peringatan';

  @override
  String get settingsBarcodeSaved => 'Pengaturan barcode disimpan';

  @override
  String get settingsPrinterSection => 'Printer Bluetooth';

  @override
  String settingsPrinterConnected(String name) {
    return 'Terhubung: $name';
  }

  @override
  String settingsPrinterDisconnected(String name) {
    return 'Terputus: $name';
  }

  @override
  String get settingsPrinterNone => 'Belum ada printer';

  @override
  String get settingsPrinterScan => 'Cari & Hubungkan';

  @override
  String get settingsPrinterReconnect => 'Reconnect';

  @override
  String get settingsPrinterConnecting => 'Connecting...';

  @override
  String get settingsPrinterConnectSuccess => 'Printer connected';

  @override
  String get settingsPrinterDisconnectSuccess => 'Printer disconnected';

  @override
  String get settingsPrinterDisconnect => 'Putuskan';

  @override
  String get settingsPrinterTestPrint => 'Tes Cetak';

  @override
  String get settingsPrinterPaperWidth => 'Ukuran Kertas';

  @override
  String get settingsPrinterPaper58 => '58 mm (32 karakter)';

  @override
  String get settingsPrinterPaper80 => '80 mm (48 karakter)';

  @override
  String get settingsPrinterSelectTitle => 'Pilih Printer Bluetooth';

  @override
  String get settingsPrinterPairedHint =>
      'Pastikan printer thermal sudah dipasangkan (paired) di pengaturan Bluetooth perangkat.';

  @override
  String get settingsPrinterNoDevices =>
      'Tidak ada perangkat Bluetooth ditemukan';

  @override
  String get settingsPrinterNotConnected => 'Printer tidak terhubung.';

  @override
  String get settingsBackupSection => 'Backup & Restore';

  @override
  String get settingsBackupReminderTitle => 'Waktunya Backup Data!';

  @override
  String get settingsBackupReminderBody =>
      'Sudah lebih dari seminggu (atau belum pernah) sejak backup terakhir. Cadangkan data Anda sekarang.';

  @override
  String settingsLastBackup(String date) {
    return 'Terakhir backup: $date';
  }

  @override
  String get settingsBackupCloud => 'Backup ke Cloud';

  @override
  String get settingsRestoreCloud => 'Restore dari Cloud';

  @override
  String get settingsRestoreCloudSubtitle => 'Restore data from cloud storage';

  @override
  String get settingsExportLocal => 'Export Lokal (.json.gz)';

  @override
  String get settingsExportLocalSubtitle => 'Save backup file to device';

  @override
  String get settingsImportLocal => 'Import Lokal (.json.gz)';

  @override
  String get settingsImportLocalSubtitle =>
      'Restore data from .json.gz / .json file';

  @override
  String get settingsBackupCloudSuccess => 'Backup berhasil diunggah ke Cloud';

  @override
  String get settingsExportLocalSuccess => 'Backup lokal berhasil dibuat';

  @override
  String get settingsRestoreSuccess => 'Restore data berhasil!';

  @override
  String get settingsConfirmRestoreTitle => 'Konfirmasi Restore';

  @override
  String get settingsConfirmRestoreBody =>
      'Restore akan MENGGANTI SEMUA DATA saat ini dengan isi backup. Lanjutkan?';

  @override
  String get settingsConfirmRestoreButton => 'Ya, Restore';

  @override
  String get settingsCloudBackupsTitle => 'Daftar Backup Cloud';

  @override
  String get settingsCloudBackupsEmpty => 'Belum ada backup di Cloud';

  @override
  String get settingsCloudBackupsLoadFailed => 'Failed to load Cloud backups';

  @override
  String get settingsBackupProgressCloudUpload =>
      'Uploading backup to Cloud...';

  @override
  String get settingsBackupProgressCloudRestore =>
      'Downloading & restoring from Cloud...';

  @override
  String get settingsBackupProgressLocalExport =>
      'Preparing local backup file...';

  @override
  String get settingsBackupProgressLocalImport =>
      'Restoring data from backup file...';

  @override
  String get settingsBackupProgressHint =>
      'Please wait and do not close the app until this finishes.';

  @override
  String get settingsDangerZone => 'Zona Bahaya';

  @override
  String get settingsClearAllData => 'Hapus Semua Data';

  @override
  String get settingsClearAllBody =>
      'Tindakan ini akan menghapus seluruh data produk, kategori, riwayat transaksi, piutang, dan pengaturan. Aksi ini tidak bisa dibatalkan.';

  @override
  String get settingsClearAllConfirm => 'Ya, Hapus Semua';

  @override
  String get settingsClearAllDone => 'Semua data dihapus';

  @override
  String errorGeneric(String message) {
    return 'Terjadi kesalahan: $message';
  }

  @override
  String get errorDatabase => 'Kesalahan database lokal.';

  @override
  String get errorNetworkOffline => 'Tidak ada koneksi internet.';

  @override
  String get errorBluetoothPermission =>
      'Izin Bluetooth diperlukan untuk mencetak struk.';

  @override
  String get errorBluetoothUnavailable =>
      'Bluetooth tidak aktif atau tidak tersedia.';

  @override
  String get errorInvalidBackupFormat => 'Format file backup tidak valid.';

  @override
  String get scannerTitle => 'Scan Barcode';

  @override
  String get scannerHint => 'Point the camera at a product barcode';

  @override
  String get scannerCameraTooltip => 'Scan with camera';

  @override
  String get scannerToggleTorch => 'Flashlight';

  @override
  String get scannerSwitchCamera => 'Switch camera';

  @override
  String get scannerPermissionDenied =>
      'Camera permission denied. Enable camera access in device settings to scan barcodes.';

  @override
  String get scannerUnavailable => 'Camera is not available on this device.';

  @override
  String get scannerErrorGeneric =>
      'Could not start the camera. Try again or enter the barcode manually.';

  @override
  String get scannerTypeManually => 'Enter Manually';

  @override
  String get settingsPrinterAutoPrint => 'Auto-Print Receipt';

  @override
  String get settingsPrinterAutoPrintHint =>
      'Automatically print after checkout when a Bluetooth printer is connected.';

  @override
  String get settingsPrinterAutoPrintOn => 'Auto';

  @override
  String get debtReceiptTitle => 'Debt Payment Receipt';

  @override
  String get debtReceiptShareButton => 'Share';

  @override
  String get debtReceiptPrintButton => 'Print';

  @override
  String get debtReceiptPaidAmount => 'Amount Paid';

  @override
  String get debtReceiptRemaining => 'Remaining Balance';

  @override
  String get debtReceiptPaidOff => 'PAID OFF';

  @override
  String get debtReceiptShareHeader => 'DEBT PAYMENT RECEIPT';

  @override
  String get debtReceiptShareFailed => 'Failed to share payment receipt';

  @override
  String get debtsViewPaymentReceipt => 'Receipt';

  @override
  String get exportCsvButton => 'Export CSV';

  @override
  String get exportSalesCsvTooltip => 'Export sales report (.csv)';

  @override
  String get exportInventoryCsvTooltip => 'Export product stock (.csv)';

  @override
  String get exportCsvEmpty => 'No data to export';

  @override
  String get exportCsvSuccess => 'CSV file ready to share';

  @override
  String get exportCsvFailed => 'Failed to generate CSV file';

  @override
  String get debtsEditCustomerTitle => 'Edit Customer';

  @override
  String get debtsCustomerUpdated => 'Customer updated';

  @override
  String get debtsCustomerDeleted => 'Customer deleted';

  @override
  String get debtsDeleteCustomerTitle => 'Delete Customer';

  @override
  String debtsDeleteCustomerConfirm(String name) {
    return 'Delete customer \"$name\"?';
  }

  @override
  String debtsDeleteCustomerBlocked(int count) {
    return 'Cannot delete: customer still has $count debt records';
  }

  @override
  String get lanSyncSectionTitle => 'Wi-Fi Sync';

  @override
  String get lanSyncSheetSubtitle =>
      'Connect multiple cashier devices on the same Wi-Fi network completely offline.';

  @override
  String get lanSyncRoleStandalone => 'Standalone';

  @override
  String get lanSyncRoleHost => 'Main Host';

  @override
  String get lanSyncRoleClient => 'Cashier Client';

  @override
  String get lanSyncStatusOff => 'Off';

  @override
  String lanSyncStatusHosting(int count) {
    return 'Host · $count Devices';
  }

  @override
  String get lanSyncStatusConnected => 'Connected';

  @override
  String get lanSyncStatusSyncing => 'Syncing...';

  @override
  String get lanSyncStatusOffline => 'Offline';

  @override
  String lanSyncStatusOfflinePending(int count) {
    return 'Offline · $count queued';
  }

  @override
  String get lanSyncStartHost => 'Start Main Host';

  @override
  String get lanSyncHostStarted => 'Wi-Fi Main Host active';

  @override
  String get lanSyncHostAddressLabel => 'LAN Address';

  @override
  String get lanSyncPairingQrHint =>
      'Scan this QR from a Cashier Client phone to pair and sync store data.';

  @override
  String get lanSyncRefreshQr => 'Refresh QR';

  @override
  String lanSyncPairedDevicesTitle(int count) {
    return 'Paired Devices ($count)';
  }

  @override
  String get lanSyncNoPairedDevices => 'No Cashier Client devices paired yet.';

  @override
  String get lanSyncRevokeDevice => 'Revoke';

  @override
  String get lanSyncRevokeConfirmTitle => 'Revoke Device?';

  @override
  String lanSyncRevokeConfirmBody(String name) {
    return '\"$name\" will no longer be able to sync until paired again.';
  }

  @override
  String get lanSyncPeerRevoked => 'Device access revoked';

  @override
  String get lanSyncBatteryHint =>
      'To keep Host syncing when screen is locked, disable battery restrictions for Kasira.';

  @override
  String get lanSyncBatteryButton => 'Battery Settings';

  @override
  String get lanSyncScanQrToPair => 'Scan Host QR Code';

  @override
  String get lanSyncClientPairHint =>
      'Scan the QR code from the Main Host on the same Wi-Fi. Clients run in Cashier-Only mode.';

  @override
  String get lanSyncPairedSuccess => 'Connected to Main Host!';

  @override
  String get lanSyncSyncedSuccess => 'Sync complete';

  @override
  String get lanSyncSyncNow => 'Sync Now';

  @override
  String lanSyncPendingCount(int count) {
    return '$count queued changes waiting to sync';
  }

  @override
  String get lanSyncAllSynced => 'All changes synced';

  @override
  String lanSyncHostPrinterReady(String name) {
    return 'Host printer ready ($name)';
  }

  @override
  String get lanSyncHostPrinterUnavailable => 'Host printer not connected';

  @override
  String get lanSyncSwitchStandalone => 'Turn Off Sync (Standalone)';

  @override
  String get lanSyncSwitchedStandalone => 'Switched to Standalone mode';

  @override
  String get lanSyncReadOnlyBanner =>
      'Cashier-Only Mode — catalog & stock are managed by the Main Host';

  @override
  String get lanSyncDeviceNameLabel => 'Device Name';
}
