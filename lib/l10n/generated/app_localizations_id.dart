// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appTitle => 'Kasira';

  @override
  String get navCashier => 'Kasir';

  @override
  String get navProducts => 'Produk';

  @override
  String get navCategories => 'Kategori';

  @override
  String get navHistory => 'Riwayat';

  @override
  String get navDebts => 'Piutang';

  @override
  String get navSettings => 'Pengaturan';

  @override
  String get commonCancel => 'Batal';

  @override
  String get commonSave => 'Simpan';

  @override
  String get commonSaving => 'Menyimpan...';

  @override
  String get commonDelete => 'Hapus';

  @override
  String get commonConfirmDelete => 'Ya, Hapus';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonDuplicate => 'Duplikat';

  @override
  String get commonAdd => 'Tambah';

  @override
  String get commonClose => 'Tutup';

  @override
  String get commonDone => 'Selesai';

  @override
  String get commonReset => 'Reset';

  @override
  String get commonRefresh => 'Muat Ulang';

  @override
  String get commonRetry => 'Coba Lagi';

  @override
  String get commonUndo => 'Urungkan';

  @override
  String get commonSearch => 'Cari...';

  @override
  String get commonAll => 'Semua';

  @override
  String get commonLoading => 'Memproses...';

  @override
  String get commonNoCategory => '— Tanpa Kategori —';

  @override
  String get commonActionCannotBeUndone => 'Aksi ini tidak bisa dibatalkan.';

  @override
  String get commonRequiredField => 'Wajib diisi';

  @override
  String get commonOfflineNotice =>
      'Anda sedang offline. Hubungkan ke internet untuk melanjutkan.';

  @override
  String get authTitle => 'Selamat Datang di Kasira';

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
  String get cashierSearchCategoryHint => 'Cari kategori...';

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
    return 'Buka Tertahan ($count)';
  }

  @override
  String get cashierAddProducts => 'Tambah Produk';

  @override
  String cashierItemRemoved(String name) {
    return '$name dihapus';
  }

  @override
  String get cashierMaxStockReached => 'Maks. stok';

  @override
  String cashierMaxStockError(int max) {
    return 'Maksimal stok tersedia: $max';
  }

  @override
  String get cashierCustomBadge => 'Manual';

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
  String get cashierContinueToPayment => 'Lanjutkan Pembayaran';

  @override
  String get cashierOpen => 'Buka';

  @override
  String get cashierResumeHeldHint => 'Ketuk untuk melanjutkan';

  @override
  String get cashierCash => 'Tunai';

  @override
  String get cashierNoDownPayment => 'Tanpa DP';

  @override
  String get cashierEnterAmountHint => 'Masukkan nominal atau pilih pecahan';

  @override
  String get cashierTapToEnlargeQr => 'Ketuk QR untuk perbesar';

  @override
  String get cashierEditQuantityTitle => 'Ubah Jumlah';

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
      'Nominal DP sudah melunasi total belanja. Gunakan Tunai atau kurangi DP.';

  @override
  String get cashierSwitchToCash => 'Pindah ke Tunai';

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
  String get cashierViewCart => 'Lihat Keranjang';

  @override
  String get cashierDecreaseQty => 'Kurangi jumlah';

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
  String get receiptShare => 'Bagikan';

  @override
  String get receiptShareFailed => 'Gagal membagikan struk';

  @override
  String get receiptTxnIdCopied => 'Nomor struk disalin';

  @override
  String receiptShareCaption(String txnId, String storeName, String total) {
    return 'Struk $txnId · $storeName · Total $total';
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
  String get receiptVoidTransaction => 'Batalkan Transaksi';

  @override
  String receiptVoidConfirmTitle(String txnId) {
    return 'Batalkan Transaksi $txnId?';
  }

  @override
  String get receiptVoidConfirmBody =>
      'Transaksi akan dihapus dari riwayat dan stok produk yang dilacak akan dikembalikan otomatis.';

  @override
  String get receiptVoidConfirmDebtNote =>
      'Catatan piutang dan pembayaran terkait transaksi ini juga akan dihapus.';

  @override
  String get receiptVoidConfirmButton => 'Ya, Batalkan';

  @override
  String get receiptVoidFailed => 'Gagal membatalkan transaksi';

  @override
  String get historyTransactionVoided =>
      'Transaksi dibatalkan & stok dikembalikan';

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
  String get productsFilterAll => 'Semua';

  @override
  String get productsFilterLowStock => 'Stok Menipis';

  @override
  String get productsFilterOutOfStock => 'Habis';

  @override
  String get productsFilterEmpty => 'Tidak ada produk sesuai filter ini';

  @override
  String get productsResetFilter => 'Reset Filter';

  @override
  String get productsRestockAction => 'Restok / Opname';

  @override
  String get productsStockHistoryAction => 'Riwayat Stok';

  @override
  String get productsStockAdjustTitle => 'Restok & Opname Stok';

  @override
  String productsStockCurrent(int stock) {
    return 'Stok saat ini: $stock';
  }

  @override
  String get productsStockModeIn => '+ Masuk';

  @override
  String get productsStockModeOut => '- Keluar';

  @override
  String get productsStockModeSet => 'Atur Stok';

  @override
  String get productsStockQtyInLabel => 'Jumlah Masuk';

  @override
  String get productsStockQtyOutLabel => 'Jumlah Keluar';

  @override
  String get productsStockQtySetLabel => 'Stok Baru (Fisik)';

  @override
  String get productsStockPreviewLabel => 'Perubahan Stok';

  @override
  String get productsStockNoteHint => 'Contoh: Kulakan pagi / Rusak';

  @override
  String get productsStockAdjustedSuccess => 'Stok diperbarui';

  @override
  String get productsStockQtyInvalid => 'Masukkan jumlah lebih dari 0';

  @override
  String get productsStockAlreadyEmpty => 'Stok sudah 0, tidak dapat dikurangi';

  @override
  String get productsStockHistoryTitle => 'Riwayat Stok';

  @override
  String get productsStockHistoryEmpty => 'Belum ada riwayat pergerakan stok';

  @override
  String get productsStockReasonSale => 'Penjualan';

  @override
  String get productsStockReasonRestock => 'Restok';

  @override
  String get productsStockReasonDeduct => 'Pengurangan';

  @override
  String get productsStockReasonOpname => 'Stok Opname';

  @override
  String get productsStockReasonVoid => 'Pembatalan Transaksi';

  @override
  String get productsStockReasonManual => 'Penyesuaian Manual';

  @override
  String get categoriesTitle => 'Kategori';

  @override
  String get categoriesEmpty => 'Belum ada kategori';

  @override
  String get categoriesNotFound => 'Kategori tidak ditemukan';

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
  String get historyPresetToday => 'Hari Ini';

  @override
  String get historyPreset7Days => '7 Hari';

  @override
  String get historyPreset30Days => '30 Hari';

  @override
  String get historyPresetAll => 'Semua';

  @override
  String get historyYesterday => 'Kemarin';

  @override
  String historyTransactionCount(int count) {
    return '$count transaksi';
  }

  @override
  String historyItemCount(int count) {
    return '$count item';
  }

  @override
  String historySoldCount(int count) {
    return '$count terjual';
  }

  @override
  String historyDpLabel(String amount) {
    return 'DP $amount';
  }

  @override
  String get historyDefaultCustomer => 'Pelanggan';

  @override
  String get historyDebtSettlementBadge => 'Pelunasan';

  @override
  String get historyDebtPaymentDetailTitle => 'Detail Pelunasan';

  @override
  String get historyPaymentNoteLabel => 'Catatan';

  @override
  String get historyShowAllEntries => 'Tampilkan Semua';

  @override
  String get historyViewAllPeriods => 'Lihat Semua Periode';

  @override
  String get historyClosingButton => 'Ringkasan';

  @override
  String get historyClosingTitle => 'Ringkasan Kasir';

  @override
  String get historyClosingExpectedCash => 'Perkiraan Uang Tunai di Laci';

  @override
  String get historyClosingExpectedCashHint =>
      'Penjualan tunai + DP & pelunasan piutang';

  @override
  String get historyClosingPaymentBreakdown => 'Rincian Pendapatan';

  @override
  String historyClosingCashSales(int count) {
    return 'Penjualan Tunai (${count}x)';
  }

  @override
  String historyClosingQrisSales(int count) {
    return 'Pembayaran QRIS (${count}x)';
  }

  @override
  String get historyClosingDebtPayments => 'DP & Pelunasan Piutang';

  @override
  String get historyClosingDebtSection => 'Ringkasan Piutang';

  @override
  String historyClosingNewDebtSales(int count) {
    return 'Transaksi Piutang (${count}x)';
  }

  @override
  String get historyClosingCashCheckTitle => 'Cek Laci Kasir (Opsional)';

  @override
  String get historyClosingActualCashLabel => 'Uang Fisik di Laci (Rp)';

  @override
  String get historyClosingVarianceMatch => 'Cocok / Pas';

  @override
  String historyClosingVarianceOver(String amount) {
    return 'Selisih Lebih +$amount';
  }

  @override
  String historyClosingVarianceShort(String amount) {
    return 'Selisih Kurang -$amount';
  }

  @override
  String get historyClosingPeriodAll => 'Semua Periode';

  @override
  String get historyClosingShare => 'Bagikan';

  @override
  String get historyClosingPrint => 'Cetak';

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
  String get debtsRemindButton => 'Pengingat';

  @override
  String get debtsReminderSheetTitle => 'Pengingat Piutang';

  @override
  String get debtsReminderSheetSubtitle =>
      'Pratinjau pesan sebelum dikirim ke WhatsApp atau aplikasi pesan lain.';

  @override
  String get debtsReminderCopy => 'Salin Pesan';

  @override
  String get debtsReminderShare => 'Bagikan';

  @override
  String get debtsReminderCopied => 'Pesan pengingat disalin';

  @override
  String debtsReminderGreeting(String customerName) {
    return 'Halo $customerName,';
  }

  @override
  String debtsReminderIntro(String storeName) {
    return 'Berikut informasi tagihan piutang yang masih berjalan di $storeName:';
  }

  @override
  String debtsReminderTotalLine(String amount) {
    return 'Total Sisa Piutang: $amount';
  }

  @override
  String debtsReminderMoreBills(int count) {
    return '...dan $count tagihan lainnya';
  }

  @override
  String get debtsReminderClosing =>
      'Terima kasih atas perhatian dan kerja samanya.';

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
  String get debtsFilterAll => 'Semua';

  @override
  String get debtsFilterActive => 'Ada Hutang';

  @override
  String get debtsFilterPaid => 'Lunas';

  @override
  String debtsDetailFilterUnpaid(int count) {
    return 'Belum Lunas ($count)';
  }

  @override
  String debtsDetailFilterPaid(int count) {
    return 'Lunas ($count)';
  }

  @override
  String debtsBillCount(int count) {
    return '$count tagihan';
  }

  @override
  String debtsAgeShortDays(int days) {
    return '$days hr';
  }

  @override
  String get debtsPhoneCopied => 'No. HP disalin';

  @override
  String debtsPaymentHistoryHeader(int count) {
    return 'Riwayat Pembayaran ($count)';
  }

  @override
  String get debtsRemainingAfterPay => 'Sisa setelah bayar';

  @override
  String get debtsWillBePaidOff => 'Lunas!';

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
  String get settingsStoreGroupTitle => 'Toko & Pembayaran';

  @override
  String get settingsHardwareGroupTitle => 'Perangkat & Kasir';

  @override
  String get settingsDataGroupTitle => 'Cadangan Data';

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
  String get settingsReceiptPreviewLabel => 'Pratinjau Struk';

  @override
  String get settingsUseDefaultFooter => 'Gunakan Default';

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
  String get settingsQrisActive => 'Aktif';

  @override
  String get settingsQrisNotSet => 'Belum diatur';

  @override
  String get settingsQrisDeleteConfirmTitle => 'Hapus Gambar QRIS?';

  @override
  String get settingsQrisDeleteConfirmBody =>
      'Gambar QRIS tidak akan lagi tampil saat pembayaran QRIS di Kasir.';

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
  String get settingsPrinterReconnect => 'Hubungkan Kembali';

  @override
  String get settingsPrinterConnecting => 'Menghubungkan...';

  @override
  String get settingsPrinterConnectSuccess => 'Printer berhasil terhubung';

  @override
  String get settingsPrinterDisconnectSuccess => 'Koneksi printer diputus';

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
  String get settingsRestoreCloudSubtitle =>
      'Pulihkan data dari penyimpanan Cloud';

  @override
  String get settingsExportLocal => 'Export Lokal (.json.gz)';

  @override
  String get settingsExportLocalSubtitle => 'Simpan file cadangan ke perangkat';

  @override
  String get settingsImportLocal => 'Import Lokal (.json.gz)';

  @override
  String get settingsImportLocalSubtitle =>
      'Pulihkan data dari file .json.gz / .json';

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
  String get settingsCloudBackupsLoadFailed =>
      'Gagal memuat daftar backup Cloud';

  @override
  String get settingsBackupProgressCloudUpload =>
      'Mengunggah backup ke Cloud...';

  @override
  String get settingsBackupProgressCloudRestore =>
      'Mengunduh & memulihkan dari Cloud...';

  @override
  String get settingsBackupProgressLocalExport =>
      'Menyiapkan file backup lokal...';

  @override
  String get settingsBackupProgressLocalImport =>
      'Memulihkan data dari file backup...';

  @override
  String get settingsBackupProgressHint =>
      'Mohon tunggu dan jangan tutup aplikasi hingga proses selesai.';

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
  String get scannerHint => 'Arahkan kamera ke barcode produk';

  @override
  String get scannerCameraTooltip => 'Scan dengan kamera';

  @override
  String get scannerToggleTorch => 'Lampu kilat';

  @override
  String get scannerSwitchCamera => 'Ganti kamera';

  @override
  String get scannerPermissionDenied =>
      'Izin kamera ditolak. Aktifkan izin kamera di pengaturan perangkat untuk memindai barcode.';

  @override
  String get scannerUnavailable => 'Kamera tidak tersedia pada perangkat ini.';

  @override
  String get scannerErrorGeneric =>
      'Tidak dapat memulai kamera. Coba lagi atau ketik barcode secara manual.';

  @override
  String get scannerTypeManually => 'Ketik Manual';

  @override
  String get settingsPrinterAutoPrint => 'Cetak Struk Otomatis';

  @override
  String get settingsPrinterAutoPrintHint =>
      'Langsung cetak saat checkout selesai jika printer Bluetooth terhubung.';

  @override
  String get settingsPrinterAutoPrintOn => 'Otomatis';

  @override
  String get debtReceiptTitle => 'Bukti Pembayaran Piutang';

  @override
  String get debtReceiptShareButton => 'Bagikan';

  @override
  String get debtReceiptPrintButton => 'Cetak';

  @override
  String get debtReceiptPaidAmount => 'Jumlah Dibayar';

  @override
  String get debtReceiptRemaining => 'Sisa Hutang';

  @override
  String get debtReceiptPaidOff => 'LUNAS';

  @override
  String get debtReceiptShareHeader => 'BUKTI PEMBAYARAN PIUTANG';

  @override
  String get debtReceiptShareFailed => 'Gagal membagikan bukti pembayaran';

  @override
  String get debtsViewPaymentReceipt => 'Bukti';

  @override
  String get exportCsvButton => 'Export CSV';

  @override
  String get exportSalesCsvTooltip => 'Export laporan penjualan (.csv)';

  @override
  String get exportInventoryCsvTooltip => 'Export daftar stok produk (.csv)';

  @override
  String get exportCsvEmpty => 'Tidak ada data untuk diekspor';

  @override
  String get exportCsvSuccess => 'File CSV siap dibagikan';

  @override
  String get exportCsvFailed => 'Gagal membuat file CSV';

  @override
  String get debtsEditCustomerTitle => 'Edit Pelanggan';

  @override
  String get debtsCustomerUpdated => 'Data pelanggan diperbarui';

  @override
  String get debtsCustomerDeleted => 'Pelanggan dihapus';

  @override
  String get debtsDeleteCustomerTitle => 'Hapus Pelanggan';

  @override
  String debtsDeleteCustomerConfirm(String name) {
    return 'Hapus pelanggan \"$name\"?';
  }

  @override
  String debtsDeleteCustomerBlocked(int count) {
    return 'Tidak bisa hapus: pelanggan masih memiliki $count catatan hutang';
  }

  @override
  String get lanSyncSectionTitle => 'Sinkronisasi Wi-Fi';

  @override
  String get lanSyncSheetSubtitle =>
      'Hubungkan beberapa perangkat kasir di jaringan Wi-Fi yang sama tanpa internet.';

  @override
  String get lanSyncRoleStandalone => 'Mandiri';

  @override
  String get lanSyncRoleHost => 'Kasir Utama';

  @override
  String get lanSyncRoleClient => 'Kasir Pembantu';

  @override
  String get lanSyncStatusOff => 'Nonaktif';

  @override
  String lanSyncStatusHosting(int count) {
    return 'Host · $count Kasir';
  }

  @override
  String get lanSyncStatusConnected => 'Terhubung';

  @override
  String get lanSyncStatusSyncing => 'Menyinkronkan...';

  @override
  String get lanSyncStatusOffline => 'Offline';

  @override
  String lanSyncStatusOfflinePending(int count) {
    return 'Offline · $count antre';
  }

  @override
  String get lanSyncStartHost => 'Aktifkan Kasir Utama';

  @override
  String get lanSyncHostStarted => 'Kasir Utama Wi-Fi aktif';

  @override
  String get lanSyncHostAddressLabel => 'Alamat LAN';

  @override
  String get lanSyncPairingQrHint =>
      'Scan QR ini dari HP Kasir Pembantu untuk pairing & menyalin data toko.';

  @override
  String get lanSyncRefreshQr => 'Perbarui QR';

  @override
  String lanSyncPairedDevicesTitle(int count) {
    return 'Perangkat Terhubung ($count)';
  }

  @override
  String get lanSyncNoPairedDevices =>
      'Belum ada perangkat Kasir Pembantu yang terhubung.';

  @override
  String get lanSyncRevokeDevice => 'Putuskan';

  @override
  String get lanSyncRevokeConfirmTitle => 'Putuskan Perangkat?';

  @override
  String lanSyncRevokeConfirmBody(String name) {
    return 'Perangkat \"$name\" tidak akan bisa menyinkronkan data lagi sampai pairing ulang.';
  }

  @override
  String get lanSyncPeerRevoked => 'Akses perangkat dicabut';

  @override
  String get lanSyncBatteryHint =>
      'Agar Host tetap aktif saat layar dikunci, matikan pembatasan baterai untuk Kasira.';

  @override
  String get lanSyncBatteryButton => 'Pengaturan Baterai';

  @override
  String get lanSyncScanQrToPair => 'Scan QR Kasir Utama';

  @override
  String get lanSyncClientPairHint =>
      'Scan QR dari Kasir Utama di Wi-Fi yang sama. Kasir Pembantu berjalan dalam Mode Kasir Saja.';

  @override
  String get lanSyncPairedSuccess => 'Berhasil terhubung ke Kasir Utama!';

  @override
  String get lanSyncSyncedSuccess => 'Sinkronisasi selesai';

  @override
  String get lanSyncSyncNow => 'Sinkronkan Sekarang';

  @override
  String lanSyncPendingCount(int count) {
    return '$count transaksi menunggu sinkronisasi';
  }

  @override
  String get lanSyncAllSynced => 'Semua data sudah tersinkronisasi';

  @override
  String lanSyncHostPrinterReady(String name) {
    return 'Printer Host siap ($name)';
  }

  @override
  String get lanSyncHostPrinterUnavailable => 'Printer Host belum terhubung';

  @override
  String get lanSyncSwitchStandalone => 'Matikan Sinkronisasi (Mandiri)';

  @override
  String get lanSyncSwitchedStandalone => 'Beralih ke mode Mandiri';

  @override
  String get lanSyncReadOnlyBanner =>
      'Mode Kasir Saja — katalog & stok dikelola oleh Kasir Utama';

  @override
  String get lanSyncDeviceNameLabel => 'Nama Perangkat';
}
