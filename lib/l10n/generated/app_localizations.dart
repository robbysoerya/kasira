import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In id, this message translates to:
  /// **'Kasira'**
  String get appTitle;

  /// No description provided for @navCashier.
  ///
  /// In id, this message translates to:
  /// **'Kasir'**
  String get navCashier;

  /// No description provided for @navProducts.
  ///
  /// In id, this message translates to:
  /// **'Produk'**
  String get navProducts;

  /// No description provided for @navCategories.
  ///
  /// In id, this message translates to:
  /// **'Kategori'**
  String get navCategories;

  /// No description provided for @navHistory.
  ///
  /// In id, this message translates to:
  /// **'Riwayat'**
  String get navHistory;

  /// No description provided for @navDebts.
  ///
  /// In id, this message translates to:
  /// **'Piutang'**
  String get navDebts;

  /// No description provided for @navSettings.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan'**
  String get navSettings;

  /// No description provided for @commonCancel.
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In id, this message translates to:
  /// **'Simpan'**
  String get commonSave;

  /// No description provided for @commonSaving.
  ///
  /// In id, this message translates to:
  /// **'Menyimpan...'**
  String get commonSaving;

  /// No description provided for @commonDelete.
  ///
  /// In id, this message translates to:
  /// **'Hapus'**
  String get commonDelete;

  /// No description provided for @commonConfirmDelete.
  ///
  /// In id, this message translates to:
  /// **'Ya, Hapus'**
  String get commonConfirmDelete;

  /// No description provided for @commonEdit.
  ///
  /// In id, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonDuplicate.
  ///
  /// In id, this message translates to:
  /// **'Duplikat'**
  String get commonDuplicate;

  /// No description provided for @commonAdd.
  ///
  /// In id, this message translates to:
  /// **'Tambah'**
  String get commonAdd;

  /// No description provided for @commonClose.
  ///
  /// In id, this message translates to:
  /// **'Tutup'**
  String get commonClose;

  /// No description provided for @commonDone.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get commonDone;

  /// No description provided for @commonReset.
  ///
  /// In id, this message translates to:
  /// **'Reset'**
  String get commonReset;

  /// No description provided for @commonRefresh.
  ///
  /// In id, this message translates to:
  /// **'Muat Ulang'**
  String get commonRefresh;

  /// No description provided for @commonRetry.
  ///
  /// In id, this message translates to:
  /// **'Coba Lagi'**
  String get commonRetry;

  /// No description provided for @commonUndo.
  ///
  /// In id, this message translates to:
  /// **'Urungkan'**
  String get commonUndo;

  /// No description provided for @commonSearch.
  ///
  /// In id, this message translates to:
  /// **'Cari...'**
  String get commonSearch;

  /// No description provided for @commonAll.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get commonAll;

  /// No description provided for @commonLoading.
  ///
  /// In id, this message translates to:
  /// **'Memproses...'**
  String get commonLoading;

  /// No description provided for @commonNoCategory.
  ///
  /// In id, this message translates to:
  /// **'— Tanpa Kategori —'**
  String get commonNoCategory;

  /// No description provided for @commonActionCannotBeUndone.
  ///
  /// In id, this message translates to:
  /// **'Aksi ini tidak bisa dibatalkan.'**
  String get commonActionCannotBeUndone;

  /// No description provided for @commonRequiredField.
  ///
  /// In id, this message translates to:
  /// **'Wajib diisi'**
  String get commonRequiredField;

  /// No description provided for @commonOfflineNotice.
  ///
  /// In id, this message translates to:
  /// **'Anda sedang offline. Hubungkan ke internet untuk melanjutkan.'**
  String get commonOfflineNotice;

  /// No description provided for @authTitle.
  ///
  /// In id, this message translates to:
  /// **'Selamat Datang di Kasira'**
  String get authTitle;

  /// No description provided for @authSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Masuk sekali secara online untuk mengaktifkan backup cloud. Setelah masuk, kasir dapat berjalan 100% offline.'**
  String get authSubtitle;

  /// No description provided for @authSignInGoogle.
  ///
  /// In id, this message translates to:
  /// **'Masuk dengan Google'**
  String get authSignInGoogle;

  /// No description provided for @authSignInHuawei.
  ///
  /// In id, this message translates to:
  /// **'Masuk dengan HUAWEI ID'**
  String get authSignInHuawei;

  /// No description provided for @authSignInFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal masuk: {message}'**
  String authSignInFailed(String message);

  /// No description provided for @authSignOut.
  ///
  /// In id, this message translates to:
  /// **'Keluar Akun'**
  String get authSignOut;

  /// No description provided for @authSignOutConfirm.
  ///
  /// In id, this message translates to:
  /// **'Keluar dari akun ini? Data transaksi lokal tetap tersimpan di perangkat.'**
  String get authSignOutConfirm;

  /// No description provided for @authContinueOfflineDemo.
  ///
  /// In id, this message translates to:
  /// **'Lanjutkan Tanpa Akun (Offline Lokal)'**
  String get authContinueOfflineDemo;

  /// No description provided for @onboardingTitle.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan Awal Toko'**
  String get onboardingTitle;

  /// No description provided for @onboardingSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Lengkapi profil toko Anda untuk header struk pembayaran.'**
  String get onboardingSubtitle;

  /// No description provided for @onboardingBackupFoundTitle.
  ///
  /// In id, this message translates to:
  /// **'Backup Cloud Ditemukan'**
  String get onboardingBackupFoundTitle;

  /// No description provided for @onboardingBackupFoundBody.
  ///
  /// In id, this message translates to:
  /// **'Ditemukan backup terakhir pada {date}. Apakah Anda ingin memulihkan data toko Anda sekarang?'**
  String onboardingBackupFoundBody(String date);

  /// No description provided for @onboardingRestoreNow.
  ///
  /// In id, this message translates to:
  /// **'Pulihkan Sekarang'**
  String get onboardingRestoreNow;

  /// No description provided for @onboardingStartFresh.
  ///
  /// In id, this message translates to:
  /// **'Mulai Baru'**
  String get onboardingStartFresh;

  /// No description provided for @cashierScanBarcodeHint.
  ///
  /// In id, this message translates to:
  /// **'Scan barcode...'**
  String get cashierScanBarcodeHint;

  /// No description provided for @cashierSearchProductHint.
  ///
  /// In id, this message translates to:
  /// **'Cari produk...'**
  String get cashierSearchProductHint;

  /// No description provided for @cashierSearchCategoryHint.
  ///
  /// In id, this message translates to:
  /// **'Cari kategori...'**
  String get cashierSearchCategoryHint;

  /// No description provided for @cashierManualProduct.
  ///
  /// In id, this message translates to:
  /// **'Produk Manual'**
  String get cashierManualProduct;

  /// No description provided for @cashierShowingProducts.
  ///
  /// In id, this message translates to:
  /// **'Menampilkan {count} produk'**
  String cashierShowingProducts(int count);

  /// No description provided for @cashierWholesale.
  ///
  /// In id, this message translates to:
  /// **'Grosir'**
  String get cashierWholesale;

  /// No description provided for @cashierCartTitle.
  ///
  /// In id, this message translates to:
  /// **'Keranjang'**
  String get cashierCartTitle;

  /// No description provided for @cashierCartItemCount.
  ///
  /// In id, this message translates to:
  /// **'({count} item)'**
  String cashierCartItemCount(int count);

  /// No description provided for @cashierTotalUnits.
  ///
  /// In id, this message translates to:
  /// **'{count} pcs'**
  String cashierTotalUnits(int count);

  /// No description provided for @cashierCartEmpty.
  ///
  /// In id, this message translates to:
  /// **'Tambah produk untuk mulai transaksi'**
  String get cashierCartEmpty;

  /// No description provided for @cashierOpenHeldCarts.
  ///
  /// In id, this message translates to:
  /// **'Buka Tertahan ({count})'**
  String cashierOpenHeldCarts(int count);

  /// No description provided for @cashierAddProducts.
  ///
  /// In id, this message translates to:
  /// **'Tambah Produk'**
  String get cashierAddProducts;

  /// No description provided for @cashierItemRemoved.
  ///
  /// In id, this message translates to:
  /// **'{name} dihapus'**
  String cashierItemRemoved(String name);

  /// No description provided for @cashierMaxStockReached.
  ///
  /// In id, this message translates to:
  /// **'Maks. stok'**
  String get cashierMaxStockReached;

  /// No description provided for @cashierMaxStockError.
  ///
  /// In id, this message translates to:
  /// **'Maksimal stok tersedia: {max}'**
  String cashierMaxStockError(int max);

  /// No description provided for @cashierCustomBadge.
  ///
  /// In id, this message translates to:
  /// **'Manual'**
  String get cashierCustomBadge;

  /// No description provided for @cashierHoldCart.
  ///
  /// In id, this message translates to:
  /// **'Tahan Transaksi'**
  String get cashierHoldCart;

  /// No description provided for @cashierHeldCartsTitle.
  ///
  /// In id, this message translates to:
  /// **'Transaksi Tertahan'**
  String get cashierHeldCartsTitle;

  /// No description provided for @cashierHeldCartEmpty.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada transaksi tertahan'**
  String get cashierHeldCartEmpty;

  /// No description provided for @cashierHoldNoteHint.
  ///
  /// In id, this message translates to:
  /// **'Contoh: Nama Pelanggan'**
  String get cashierHoldNoteHint;

  /// No description provided for @cashierHoldNoteLabel.
  ///
  /// In id, this message translates to:
  /// **'Catatan (Opsional)'**
  String get cashierHoldNoteLabel;

  /// No description provided for @cashierHoldDescription.
  ///
  /// In id, this message translates to:
  /// **'Transaksi akan disimpan sementara sehingga Anda dapat melayani pelanggan lain.'**
  String get cashierHoldDescription;

  /// No description provided for @cashierHoldSuccess.
  ///
  /// In id, this message translates to:
  /// **'Transaksi berhasil ditahan'**
  String get cashierHoldSuccess;

  /// No description provided for @cashierResume.
  ///
  /// In id, this message translates to:
  /// **'Lanjutkan'**
  String get cashierResume;

  /// No description provided for @cashierResumeOverwriteWarning.
  ///
  /// In id, this message translates to:
  /// **'Keranjang saat ini tidak kosong. Melanjutkan transaksi tertahan akan menggantikan keranjang saat ini.'**
  String get cashierResumeOverwriteWarning;

  /// No description provided for @cashierResumeConfirm.
  ///
  /// In id, this message translates to:
  /// **'Tetap Lanjutkan'**
  String get cashierResumeConfirm;

  /// No description provided for @cashierTotal.
  ///
  /// In id, this message translates to:
  /// **'Total'**
  String get cashierTotal;

  /// No description provided for @cashierPay.
  ///
  /// In id, this message translates to:
  /// **'Bayar'**
  String get cashierPay;

  /// No description provided for @cashierContinueToPayment.
  ///
  /// In id, this message translates to:
  /// **'Lanjutkan Pembayaran'**
  String get cashierContinueToPayment;

  /// No description provided for @cashierOpen.
  ///
  /// In id, this message translates to:
  /// **'Buka'**
  String get cashierOpen;

  /// No description provided for @cashierResumeHeldHint.
  ///
  /// In id, this message translates to:
  /// **'Ketuk untuk melanjutkan'**
  String get cashierResumeHeldHint;

  /// No description provided for @cashierCash.
  ///
  /// In id, this message translates to:
  /// **'Tunai'**
  String get cashierCash;

  /// No description provided for @cashierNoDownPayment.
  ///
  /// In id, this message translates to:
  /// **'Tanpa DP'**
  String get cashierNoDownPayment;

  /// No description provided for @cashierEnterAmountHint.
  ///
  /// In id, this message translates to:
  /// **'Masukkan nominal atau pilih pecahan'**
  String get cashierEnterAmountHint;

  /// No description provided for @cashierTapToEnlargeQr.
  ///
  /// In id, this message translates to:
  /// **'Ketuk QR untuk perbesar'**
  String get cashierTapToEnlargeQr;

  /// No description provided for @cashierEditQuantityTitle.
  ///
  /// In id, this message translates to:
  /// **'Ubah Jumlah'**
  String get cashierEditQuantityTitle;

  /// No description provided for @cashierChange.
  ///
  /// In id, this message translates to:
  /// **'Kembalian'**
  String get cashierChange;

  /// No description provided for @cashierShortage.
  ///
  /// In id, this message translates to:
  /// **'Kurang'**
  String get cashierShortage;

  /// No description provided for @cashierExactCash.
  ///
  /// In id, this message translates to:
  /// **'Uang Pas'**
  String get cashierExactCash;

  /// No description provided for @cashierDebt.
  ///
  /// In id, this message translates to:
  /// **'Hutang'**
  String get cashierDebt;

  /// No description provided for @cashierDebtZeroWarning.
  ///
  /// In id, this message translates to:
  /// **'Nominal DP sudah melunasi total belanja. Gunakan Tunai atau kurangi DP.'**
  String get cashierDebtZeroWarning;

  /// No description provided for @cashierSwitchToCash.
  ///
  /// In id, this message translates to:
  /// **'Pindah ke Tunai'**
  String get cashierSwitchToCash;

  /// No description provided for @cashierQris.
  ///
  /// In id, this message translates to:
  /// **'QRIS'**
  String get cashierQris;

  /// No description provided for @cashierOutOfStock.
  ///
  /// In id, this message translates to:
  /// **'Stok habis!'**
  String get cashierOutOfStock;

  /// No description provided for @cashierProductAdded.
  ///
  /// In id, this message translates to:
  /// **'{name} ditambahkan'**
  String cashierProductAdded(String name);

  /// No description provided for @cashierBarcodeNotRegistered.
  ///
  /// In id, this message translates to:
  /// **'Barcode tidak terdaftar: {code}'**
  String cashierBarcodeNotRegistered(String code);

  /// No description provided for @cashierRegisterNewProduct.
  ///
  /// In id, this message translates to:
  /// **'Register Produk Baru'**
  String get cashierRegisterNewProduct;

  /// No description provided for @cashierPickProductTitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih Produk'**
  String get cashierPickProductTitle;

  /// No description provided for @cashierDuplicateBarcodeInfo.
  ///
  /// In id, this message translates to:
  /// **'Barcode {code} ditemukan di {count} produk'**
  String cashierDuplicateBarcodeInfo(String code, int count);

  /// No description provided for @cashierAddManualProductTitle.
  ///
  /// In id, this message translates to:
  /// **'Tambah Produk Manual'**
  String get cashierAddManualProductTitle;

  /// No description provided for @cashierAddToCart.
  ///
  /// In id, this message translates to:
  /// **'Tambah ke Keranjang'**
  String get cashierAddToCart;

  /// No description provided for @cashierSaveAndAdd.
  ///
  /// In id, this message translates to:
  /// **'Simpan & Tambah'**
  String get cashierSaveAndAdd;

  /// No description provided for @cashierConfirmPaymentTitle.
  ///
  /// In id, this message translates to:
  /// **'Konfirmasi Pembayaran'**
  String get cashierConfirmPaymentTitle;

  /// No description provided for @cashierTotalPaid.
  ///
  /// In id, this message translates to:
  /// **'Total Dibayar'**
  String get cashierTotalPaid;

  /// No description provided for @cashierTotalPurchase.
  ///
  /// In id, this message translates to:
  /// **'Total Belanja'**
  String get cashierTotalPurchase;

  /// No description provided for @cashierConfirmPaymentButton.
  ///
  /// In id, this message translates to:
  /// **'Konfirmasi Pembayaran'**
  String get cashierConfirmPaymentButton;

  /// No description provided for @cashierConfirmResetTitle.
  ///
  /// In id, this message translates to:
  /// **'Konfirmasi Reset'**
  String get cashierConfirmResetTitle;

  /// No description provided for @cashierConfirmResetBody.
  ///
  /// In id, this message translates to:
  /// **'Apakah Anda yakin ingin mengosongkan keranjang?'**
  String get cashierConfirmResetBody;

  /// No description provided for @cashierConfirmResetButton.
  ///
  /// In id, this message translates to:
  /// **'Ya, Kosongkan'**
  String get cashierConfirmResetButton;

  /// No description provided for @cashierQrisPaymentTitle.
  ///
  /// In id, this message translates to:
  /// **'Pembayaran QRIS'**
  String get cashierQrisPaymentTitle;

  /// No description provided for @cashierQrisNoImage.
  ///
  /// In id, this message translates to:
  /// **'Gambar QRIS belum diatur. Pergi ke Pengaturan untuk menambahkan gambar QRIS.'**
  String get cashierQrisNoImage;

  /// No description provided for @cashierQrisTotalLabel.
  ///
  /// In id, this message translates to:
  /// **'Total yang harus dibayar'**
  String get cashierQrisTotalLabel;

  /// No description provided for @cashierQrisInstruction.
  ///
  /// In id, this message translates to:
  /// **'Minta pelanggan scan QR di atas, lalu konfirmasi setelah pembayaran diterima.'**
  String get cashierQrisInstruction;

  /// No description provided for @cashierQrisConfirmButton.
  ///
  /// In id, this message translates to:
  /// **'Pembayaran Diterima'**
  String get cashierQrisConfirmButton;

  /// No description provided for @cashierSelectCustomerDebtTitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih Pelanggan — Hutang'**
  String get cashierSelectCustomerDebtTitle;

  /// No description provided for @cashierConfirmDebtTitle.
  ///
  /// In id, this message translates to:
  /// **'Konfirmasi Hutang'**
  String get cashierConfirmDebtTitle;

  /// No description provided for @cashierRecordDebtFor.
  ///
  /// In id, this message translates to:
  /// **'Catat Hutang Untuk'**
  String get cashierRecordDebtFor;

  /// No description provided for @cashierDownPayment.
  ///
  /// In id, this message translates to:
  /// **'Dibayar Awal (DP)'**
  String get cashierDownPayment;

  /// No description provided for @cashierTotalDebt.
  ///
  /// In id, this message translates to:
  /// **'Total Hutang'**
  String get cashierTotalDebt;

  /// No description provided for @cashierConfirmDebtButton.
  ///
  /// In id, this message translates to:
  /// **'Ya, Catat Hutang'**
  String get cashierConfirmDebtButton;

  /// No description provided for @cashierTransactionSuccess.
  ///
  /// In id, this message translates to:
  /// **'Transaksi berhasil!'**
  String get cashierTransactionSuccess;

  /// No description provided for @cashierQrisSuccess.
  ///
  /// In id, this message translates to:
  /// **'Pembayaran QRIS berhasil!'**
  String get cashierQrisSuccess;

  /// No description provided for @cashierDebtRecorded.
  ///
  /// In id, this message translates to:
  /// **'Hutang {customer} dicatat!'**
  String cashierDebtRecorded(String customer);

  /// No description provided for @cashierViewCart.
  ///
  /// In id, this message translates to:
  /// **'Lihat Keranjang'**
  String get cashierViewCart;

  /// No description provided for @cashierDecreaseQty.
  ///
  /// In id, this message translates to:
  /// **'Kurangi jumlah'**
  String get cashierDecreaseQty;

  /// No description provided for @receiptTitle.
  ///
  /// In id, this message translates to:
  /// **'Transaksi Berhasil'**
  String get receiptTitle;

  /// No description provided for @receiptTime.
  ///
  /// In id, this message translates to:
  /// **'Waktu'**
  String get receiptTime;

  /// No description provided for @receiptTransactionNumber.
  ///
  /// In id, this message translates to:
  /// **'No. Transaksi'**
  String get receiptTransactionNumber;

  /// No description provided for @receiptMethod.
  ///
  /// In id, this message translates to:
  /// **'Metode'**
  String get receiptMethod;

  /// No description provided for @receiptPaidFull.
  ///
  /// In id, this message translates to:
  /// **'Lunas'**
  String get receiptPaidFull;

  /// No description provided for @receiptRemainingDebt.
  ///
  /// In id, this message translates to:
  /// **'Sisa {amount} (Hutang)'**
  String receiptRemainingDebt(String amount);

  /// No description provided for @receiptPrint.
  ///
  /// In id, this message translates to:
  /// **'Cetak'**
  String get receiptPrint;

  /// No description provided for @receiptReprint.
  ///
  /// In id, this message translates to:
  /// **'Cetak Ulang'**
  String get receiptReprint;

  /// No description provided for @receiptShare.
  ///
  /// In id, this message translates to:
  /// **'Bagikan'**
  String get receiptShare;

  /// No description provided for @receiptShareFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal membagikan struk'**
  String get receiptShareFailed;

  /// No description provided for @receiptTxnIdCopied.
  ///
  /// In id, this message translates to:
  /// **'Nomor struk disalin'**
  String get receiptTxnIdCopied;

  /// No description provided for @receiptShareCaption.
  ///
  /// In id, this message translates to:
  /// **'Struk {txnId} · {storeName} · Total {total}'**
  String receiptShareCaption(String txnId, String storeName, String total);

  /// No description provided for @receiptPrintSuccess.
  ///
  /// In id, this message translates to:
  /// **'Berhasil print!'**
  String get receiptPrintSuccess;

  /// No description provided for @receiptDefaultFooter.
  ///
  /// In id, this message translates to:
  /// **'Terima kasih!'**
  String get receiptDefaultFooter;

  /// No description provided for @receiptDateLabel.
  ///
  /// In id, this message translates to:
  /// **'Tanggal'**
  String get receiptDateLabel;

  /// No description provided for @receiptTimeLabel.
  ///
  /// In id, this message translates to:
  /// **'Jam'**
  String get receiptTimeLabel;

  /// No description provided for @receiptNumberLabel.
  ///
  /// In id, this message translates to:
  /// **'No'**
  String get receiptNumberLabel;

  /// No description provided for @receiptVoidTransaction.
  ///
  /// In id, this message translates to:
  /// **'Batalkan Transaksi'**
  String get receiptVoidTransaction;

  /// No description provided for @receiptVoidConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Batalkan Transaksi {txnId}?'**
  String receiptVoidConfirmTitle(String txnId);

  /// No description provided for @receiptVoidConfirmBody.
  ///
  /// In id, this message translates to:
  /// **'Transaksi akan dihapus dari riwayat dan stok produk yang dilacak akan dikembalikan otomatis.'**
  String get receiptVoidConfirmBody;

  /// No description provided for @receiptVoidConfirmDebtNote.
  ///
  /// In id, this message translates to:
  /// **'Catatan piutang dan pembayaran terkait transaksi ini juga akan dihapus.'**
  String get receiptVoidConfirmDebtNote;

  /// No description provided for @receiptVoidConfirmButton.
  ///
  /// In id, this message translates to:
  /// **'Ya, Batalkan'**
  String get receiptVoidConfirmButton;

  /// No description provided for @receiptVoidFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal membatalkan transaksi'**
  String get receiptVoidFailed;

  /// No description provided for @historyTransactionVoided.
  ///
  /// In id, this message translates to:
  /// **'Transaksi dibatalkan & stok dikembalikan'**
  String get historyTransactionVoided;

  /// No description provided for @productsTitle.
  ///
  /// In id, this message translates to:
  /// **'Produk'**
  String get productsTitle;

  /// No description provided for @productsAddFirst.
  ///
  /// In id, this message translates to:
  /// **'Tambah produk pertama'**
  String get productsAddFirst;

  /// No description provided for @productsEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada produk'**
  String get productsEmpty;

  /// No description provided for @productsNotFound.
  ///
  /// In id, this message translates to:
  /// **'Produk tidak ditemukan'**
  String get productsNotFound;

  /// No description provided for @productsAddTitle.
  ///
  /// In id, this message translates to:
  /// **'Tambah Produk'**
  String get productsAddTitle;

  /// No description provided for @productsEditTitle.
  ///
  /// In id, this message translates to:
  /// **'Edit Produk'**
  String get productsEditTitle;

  /// No description provided for @productsDuplicateTitle.
  ///
  /// In id, this message translates to:
  /// **'Duplikat Produk'**
  String get productsDuplicateTitle;

  /// No description provided for @productsNameLabel.
  ///
  /// In id, this message translates to:
  /// **'Nama Produk'**
  String get productsNameLabel;

  /// No description provided for @productsCategoryLabel.
  ///
  /// In id, this message translates to:
  /// **'Kategori'**
  String get productsCategoryLabel;

  /// No description provided for @productsBarcodeLabel.
  ///
  /// In id, this message translates to:
  /// **'Barcode (opsional)'**
  String get productsBarcodeLabel;

  /// No description provided for @productsPriceLabel.
  ///
  /// In id, this message translates to:
  /// **'Harga Jual (Rp)'**
  String get productsPriceLabel;

  /// No description provided for @productsWholesalePriceLabel.
  ///
  /// In id, this message translates to:
  /// **'Harga Grosir (Rp)'**
  String get productsWholesalePriceLabel;

  /// No description provided for @productsTrackStockLabel.
  ///
  /// In id, this message translates to:
  /// **'Aktifkan stok'**
  String get productsTrackStockLabel;

  /// No description provided for @productsInitialStockLabel.
  ///
  /// In id, this message translates to:
  /// **'Stok Awal'**
  String get productsInitialStockLabel;

  /// No description provided for @productsLowStockThresholdLabel.
  ///
  /// In id, this message translates to:
  /// **'Batas Stok Rendah'**
  String get productsLowStockThresholdLabel;

  /// No description provided for @productsQuantityLabel.
  ///
  /// In id, this message translates to:
  /// **'Kuantitas'**
  String get productsQuantityLabel;

  /// No description provided for @productsStockBadge.
  ///
  /// In id, this message translates to:
  /// **'Stok: {stock}'**
  String productsStockBadge(int stock);

  /// No description provided for @productsNoStock.
  ///
  /// In id, this message translates to:
  /// **'Tanpa Stok'**
  String get productsNoStock;

  /// No description provided for @productsOutOfStock.
  ///
  /// In id, this message translates to:
  /// **'Habis'**
  String get productsOutOfStock;

  /// No description provided for @productsLowStock.
  ///
  /// In id, this message translates to:
  /// **'Stok Rendah'**
  String get productsLowStock;

  /// No description provided for @productsSaved.
  ///
  /// In id, this message translates to:
  /// **'Produk ditambahkan'**
  String get productsSaved;

  /// No description provided for @productsUpdated.
  ///
  /// In id, this message translates to:
  /// **'Produk diperbarui'**
  String get productsUpdated;

  /// No description provided for @productsDeleted.
  ///
  /// In id, this message translates to:
  /// **'Produk dihapus'**
  String get productsDeleted;

  /// No description provided for @productsDeleteTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus Produk'**
  String get productsDeleteTitle;

  /// No description provided for @productsDeleteConfirm.
  ///
  /// In id, this message translates to:
  /// **'Hapus produk \"{name}\"?'**
  String productsDeleteConfirm(String name);

  /// No description provided for @productsFilterAll.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get productsFilterAll;

  /// No description provided for @productsFilterLowStock.
  ///
  /// In id, this message translates to:
  /// **'Stok Menipis'**
  String get productsFilterLowStock;

  /// No description provided for @productsFilterOutOfStock.
  ///
  /// In id, this message translates to:
  /// **'Habis'**
  String get productsFilterOutOfStock;

  /// No description provided for @productsFilterEmpty.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada produk sesuai filter ini'**
  String get productsFilterEmpty;

  /// No description provided for @productsResetFilter.
  ///
  /// In id, this message translates to:
  /// **'Reset Filter'**
  String get productsResetFilter;

  /// No description provided for @productsRestockAction.
  ///
  /// In id, this message translates to:
  /// **'Restok / Opname'**
  String get productsRestockAction;

  /// No description provided for @productsStockHistoryAction.
  ///
  /// In id, this message translates to:
  /// **'Riwayat Stok'**
  String get productsStockHistoryAction;

  /// No description provided for @productsStockAdjustTitle.
  ///
  /// In id, this message translates to:
  /// **'Restok & Opname Stok'**
  String get productsStockAdjustTitle;

  /// No description provided for @productsStockCurrent.
  ///
  /// In id, this message translates to:
  /// **'Stok saat ini: {stock}'**
  String productsStockCurrent(int stock);

  /// No description provided for @productsStockModeIn.
  ///
  /// In id, this message translates to:
  /// **'+ Masuk'**
  String get productsStockModeIn;

  /// No description provided for @productsStockModeOut.
  ///
  /// In id, this message translates to:
  /// **'- Keluar'**
  String get productsStockModeOut;

  /// No description provided for @productsStockModeSet.
  ///
  /// In id, this message translates to:
  /// **'Atur Stok'**
  String get productsStockModeSet;

  /// No description provided for @productsStockQtyInLabel.
  ///
  /// In id, this message translates to:
  /// **'Jumlah Masuk'**
  String get productsStockQtyInLabel;

  /// No description provided for @productsStockQtyOutLabel.
  ///
  /// In id, this message translates to:
  /// **'Jumlah Keluar'**
  String get productsStockQtyOutLabel;

  /// No description provided for @productsStockQtySetLabel.
  ///
  /// In id, this message translates to:
  /// **'Stok Baru (Fisik)'**
  String get productsStockQtySetLabel;

  /// No description provided for @productsStockPreviewLabel.
  ///
  /// In id, this message translates to:
  /// **'Perubahan Stok'**
  String get productsStockPreviewLabel;

  /// No description provided for @productsStockNoteHint.
  ///
  /// In id, this message translates to:
  /// **'Contoh: Kulakan pagi / Rusak'**
  String get productsStockNoteHint;

  /// No description provided for @productsStockAdjustedSuccess.
  ///
  /// In id, this message translates to:
  /// **'Stok diperbarui'**
  String get productsStockAdjustedSuccess;

  /// No description provided for @productsStockQtyInvalid.
  ///
  /// In id, this message translates to:
  /// **'Masukkan jumlah lebih dari 0'**
  String get productsStockQtyInvalid;

  /// No description provided for @productsStockAlreadyEmpty.
  ///
  /// In id, this message translates to:
  /// **'Stok sudah 0, tidak dapat dikurangi'**
  String get productsStockAlreadyEmpty;

  /// No description provided for @productsStockHistoryTitle.
  ///
  /// In id, this message translates to:
  /// **'Riwayat Stok'**
  String get productsStockHistoryTitle;

  /// No description provided for @productsStockHistoryEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada riwayat pergerakan stok'**
  String get productsStockHistoryEmpty;

  /// No description provided for @productsStockReasonSale.
  ///
  /// In id, this message translates to:
  /// **'Penjualan'**
  String get productsStockReasonSale;

  /// No description provided for @productsStockReasonRestock.
  ///
  /// In id, this message translates to:
  /// **'Restok'**
  String get productsStockReasonRestock;

  /// No description provided for @productsStockReasonDeduct.
  ///
  /// In id, this message translates to:
  /// **'Pengurangan'**
  String get productsStockReasonDeduct;

  /// No description provided for @productsStockReasonOpname.
  ///
  /// In id, this message translates to:
  /// **'Stok Opname'**
  String get productsStockReasonOpname;

  /// No description provided for @productsStockReasonVoid.
  ///
  /// In id, this message translates to:
  /// **'Pembatalan Transaksi'**
  String get productsStockReasonVoid;

  /// No description provided for @productsStockReasonManual.
  ///
  /// In id, this message translates to:
  /// **'Penyesuaian Manual'**
  String get productsStockReasonManual;

  /// No description provided for @categoriesTitle.
  ///
  /// In id, this message translates to:
  /// **'Kategori'**
  String get categoriesTitle;

  /// No description provided for @categoriesEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada kategori'**
  String get categoriesEmpty;

  /// No description provided for @categoriesNotFound.
  ///
  /// In id, this message translates to:
  /// **'Kategori tidak ditemukan'**
  String get categoriesNotFound;

  /// No description provided for @categoriesAddFirst.
  ///
  /// In id, this message translates to:
  /// **'Tambah kategori pertama'**
  String get categoriesAddFirst;

  /// No description provided for @categoriesAddTitle.
  ///
  /// In id, this message translates to:
  /// **'Tambah Kategori'**
  String get categoriesAddTitle;

  /// No description provided for @categoriesEditTitle.
  ///
  /// In id, this message translates to:
  /// **'Edit Kategori'**
  String get categoriesEditTitle;

  /// No description provided for @categoriesNameLabel.
  ///
  /// In id, this message translates to:
  /// **'Nama Kategori'**
  String get categoriesNameLabel;

  /// No description provided for @categoriesNameHint.
  ///
  /// In id, this message translates to:
  /// **'Contoh: Makanan'**
  String get categoriesNameHint;

  /// No description provided for @categoriesAdded.
  ///
  /// In id, this message translates to:
  /// **'Kategori ditambahkan'**
  String get categoriesAdded;

  /// No description provided for @categoriesUpdated.
  ///
  /// In id, this message translates to:
  /// **'Kategori diperbarui'**
  String get categoriesUpdated;

  /// No description provided for @categoriesDeleted.
  ///
  /// In id, this message translates to:
  /// **'Kategori dihapus'**
  String get categoriesDeleted;

  /// No description provided for @categoriesDeleteBlocked.
  ///
  /// In id, this message translates to:
  /// **'Tidak bisa hapus: ada {count} produk dalam kategori ini'**
  String categoriesDeleteBlocked(int count);

  /// No description provided for @categoriesDeleteTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus Kategori'**
  String get categoriesDeleteTitle;

  /// No description provided for @categoriesDeleteConfirm.
  ///
  /// In id, this message translates to:
  /// **'Hapus kategori \"{name}\"?'**
  String categoriesDeleteConfirm(String name);

  /// No description provided for @historyTitle.
  ///
  /// In id, this message translates to:
  /// **'Riwayat Transaksi'**
  String get historyTitle;

  /// No description provided for @historyRevenue.
  ///
  /// In id, this message translates to:
  /// **'Total Pendapatan'**
  String get historyRevenue;

  /// No description provided for @historyRevenueToday.
  ///
  /// In id, this message translates to:
  /// **'Total Pendapatan Hari Ini'**
  String get historyRevenueToday;

  /// No description provided for @historyRemainingDebt.
  ///
  /// In id, this message translates to:
  /// **'Sisa Piutang'**
  String get historyRemainingDebt;

  /// No description provided for @historyBestSeller.
  ///
  /// In id, this message translates to:
  /// **'Produk Terlaris'**
  String get historyBestSeller;

  /// No description provided for @historyLargestTransaction.
  ///
  /// In id, this message translates to:
  /// **'Transaksi Terbesar'**
  String get historyLargestTransaction;

  /// No description provided for @historyFilterAll.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get historyFilterAll;

  /// No description provided for @historyFilterPos.
  ///
  /// In id, this message translates to:
  /// **'Kasir (POS)'**
  String get historyFilterPos;

  /// No description provided for @historyFilterDebtPayment.
  ///
  /// In id, this message translates to:
  /// **'Piutang'**
  String get historyFilterDebtPayment;

  /// No description provided for @historyEmptyPeriod.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada transaksi pada periode ini'**
  String get historyEmptyPeriod;

  /// No description provided for @historyEmptyAll.
  ///
  /// In id, this message translates to:
  /// **'Belum ada catatan'**
  String get historyEmptyAll;

  /// No description provided for @historyDebtSettlement.
  ///
  /// In id, this message translates to:
  /// **'PELUNASAN PIUTANG'**
  String get historyDebtSettlement;

  /// No description provided for @historyDetailTitle.
  ///
  /// In id, this message translates to:
  /// **'Detail {txnId}'**
  String historyDetailTitle(String txnId);

  /// No description provided for @historySelectDateRange.
  ///
  /// In id, this message translates to:
  /// **'Pilih Tanggal'**
  String get historySelectDateRange;

  /// No description provided for @historyPresetToday.
  ///
  /// In id, this message translates to:
  /// **'Hari Ini'**
  String get historyPresetToday;

  /// No description provided for @historyPreset7Days.
  ///
  /// In id, this message translates to:
  /// **'7 Hari'**
  String get historyPreset7Days;

  /// No description provided for @historyPreset30Days.
  ///
  /// In id, this message translates to:
  /// **'30 Hari'**
  String get historyPreset30Days;

  /// No description provided for @historyPresetAll.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get historyPresetAll;

  /// No description provided for @historyYesterday.
  ///
  /// In id, this message translates to:
  /// **'Kemarin'**
  String get historyYesterday;

  /// No description provided for @historyTransactionCount.
  ///
  /// In id, this message translates to:
  /// **'{count} transaksi'**
  String historyTransactionCount(int count);

  /// No description provided for @historyItemCount.
  ///
  /// In id, this message translates to:
  /// **'{count} item'**
  String historyItemCount(int count);

  /// No description provided for @historySoldCount.
  ///
  /// In id, this message translates to:
  /// **'{count} terjual'**
  String historySoldCount(int count);

  /// No description provided for @historyDpLabel.
  ///
  /// In id, this message translates to:
  /// **'DP {amount}'**
  String historyDpLabel(String amount);

  /// No description provided for @historyDefaultCustomer.
  ///
  /// In id, this message translates to:
  /// **'Pelanggan'**
  String get historyDefaultCustomer;

  /// No description provided for @historyDebtSettlementBadge.
  ///
  /// In id, this message translates to:
  /// **'Pelunasan'**
  String get historyDebtSettlementBadge;

  /// No description provided for @historyDebtPaymentDetailTitle.
  ///
  /// In id, this message translates to:
  /// **'Detail Pelunasan'**
  String get historyDebtPaymentDetailTitle;

  /// No description provided for @historyPaymentNoteLabel.
  ///
  /// In id, this message translates to:
  /// **'Catatan'**
  String get historyPaymentNoteLabel;

  /// No description provided for @historyShowAllEntries.
  ///
  /// In id, this message translates to:
  /// **'Tampilkan Semua'**
  String get historyShowAllEntries;

  /// No description provided for @historyViewAllPeriods.
  ///
  /// In id, this message translates to:
  /// **'Lihat Semua Periode'**
  String get historyViewAllPeriods;

  /// No description provided for @historyClosingButton.
  ///
  /// In id, this message translates to:
  /// **'Ringkasan'**
  String get historyClosingButton;

  /// No description provided for @historyClosingTitle.
  ///
  /// In id, this message translates to:
  /// **'Ringkasan Kasir'**
  String get historyClosingTitle;

  /// No description provided for @historyClosingExpectedCash.
  ///
  /// In id, this message translates to:
  /// **'Perkiraan Uang Tunai di Laci'**
  String get historyClosingExpectedCash;

  /// No description provided for @historyClosingExpectedCashHint.
  ///
  /// In id, this message translates to:
  /// **'Penjualan tunai + DP & pelunasan piutang'**
  String get historyClosingExpectedCashHint;

  /// No description provided for @historyClosingPaymentBreakdown.
  ///
  /// In id, this message translates to:
  /// **'Rincian Pendapatan'**
  String get historyClosingPaymentBreakdown;

  /// No description provided for @historyClosingCashSales.
  ///
  /// In id, this message translates to:
  /// **'Penjualan Tunai ({count}x)'**
  String historyClosingCashSales(int count);

  /// No description provided for @historyClosingQrisSales.
  ///
  /// In id, this message translates to:
  /// **'Pembayaran QRIS ({count}x)'**
  String historyClosingQrisSales(int count);

  /// No description provided for @historyClosingDebtPayments.
  ///
  /// In id, this message translates to:
  /// **'DP & Pelunasan Piutang'**
  String get historyClosingDebtPayments;

  /// No description provided for @historyClosingDebtSection.
  ///
  /// In id, this message translates to:
  /// **'Ringkasan Piutang'**
  String get historyClosingDebtSection;

  /// No description provided for @historyClosingNewDebtSales.
  ///
  /// In id, this message translates to:
  /// **'Transaksi Piutang ({count}x)'**
  String historyClosingNewDebtSales(int count);

  /// No description provided for @historyClosingCashCheckTitle.
  ///
  /// In id, this message translates to:
  /// **'Cek Laci Kasir (Opsional)'**
  String get historyClosingCashCheckTitle;

  /// No description provided for @historyClosingActualCashLabel.
  ///
  /// In id, this message translates to:
  /// **'Uang Fisik di Laci (Rp)'**
  String get historyClosingActualCashLabel;

  /// No description provided for @historyClosingVarianceMatch.
  ///
  /// In id, this message translates to:
  /// **'Cocok / Pas'**
  String get historyClosingVarianceMatch;

  /// No description provided for @historyClosingVarianceOver.
  ///
  /// In id, this message translates to:
  /// **'Selisih Lebih +{amount}'**
  String historyClosingVarianceOver(String amount);

  /// No description provided for @historyClosingVarianceShort.
  ///
  /// In id, this message translates to:
  /// **'Selisih Kurang -{amount}'**
  String historyClosingVarianceShort(String amount);

  /// No description provided for @historyClosingPeriodAll.
  ///
  /// In id, this message translates to:
  /// **'Semua Periode'**
  String get historyClosingPeriodAll;

  /// No description provided for @historyClosingShare.
  ///
  /// In id, this message translates to:
  /// **'Bagikan'**
  String get historyClosingShare;

  /// No description provided for @historyClosingPrint.
  ///
  /// In id, this message translates to:
  /// **'Cetak'**
  String get historyClosingPrint;

  /// No description provided for @debtsTitle.
  ///
  /// In id, this message translates to:
  /// **'Piutang'**
  String get debtsTitle;

  /// No description provided for @debtsSearchCustomerHint.
  ///
  /// In id, this message translates to:
  /// **'Cari nama / no HP...'**
  String get debtsSearchCustomerHint;

  /// No description provided for @debtsNoCustomers.
  ///
  /// In id, this message translates to:
  /// **'Belum ada pelanggan'**
  String get debtsNoCustomers;

  /// No description provided for @debtsCustomerNotFound.
  ///
  /// In id, this message translates to:
  /// **'Pelanggan tidak ditemukan'**
  String get debtsCustomerNotFound;

  /// No description provided for @debtsSelectCustomerPrompt.
  ///
  /// In id, this message translates to:
  /// **'Pilih pelanggan untuk melihat detail hutang'**
  String get debtsSelectCustomerPrompt;

  /// No description provided for @debtsAddCustomer.
  ///
  /// In id, this message translates to:
  /// **'Tambah Pelanggan'**
  String get debtsAddCustomer;

  /// No description provided for @debtsNewCustomer.
  ///
  /// In id, this message translates to:
  /// **'Pelanggan Baru'**
  String get debtsNewCustomer;

  /// No description provided for @debtsCustomerNameLabel.
  ///
  /// In id, this message translates to:
  /// **'Nama Pelanggan'**
  String get debtsCustomerNameLabel;

  /// No description provided for @debtsCustomerPhoneLabel.
  ///
  /// In id, this message translates to:
  /// **'No. HP / WhatsApp'**
  String get debtsCustomerPhoneLabel;

  /// No description provided for @debtsCustomerAdded.
  ///
  /// In id, this message translates to:
  /// **'Pelanggan ditambahkan'**
  String get debtsCustomerAdded;

  /// No description provided for @debtsCustomerNameExists.
  ///
  /// In id, this message translates to:
  /// **'Nama pelanggan sudah digunakan'**
  String get debtsCustomerNameExists;

  /// No description provided for @debtsAllPaid.
  ///
  /// In id, this message translates to:
  /// **'Semua Lunas'**
  String get debtsAllPaid;

  /// No description provided for @debtsRemainingChip.
  ///
  /// In id, this message translates to:
  /// **'Sisa: {amount}'**
  String debtsRemainingChip(String amount);

  /// No description provided for @debtsPayAllButton.
  ///
  /// In id, this message translates to:
  /// **'Bayar Hutang'**
  String get debtsPayAllButton;

  /// No description provided for @debtsRemindButton.
  ///
  /// In id, this message translates to:
  /// **'Pengingat'**
  String get debtsRemindButton;

  /// No description provided for @debtsReminderSheetTitle.
  ///
  /// In id, this message translates to:
  /// **'Pengingat Piutang'**
  String get debtsReminderSheetTitle;

  /// No description provided for @debtsReminderSheetSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Pratinjau pesan sebelum dikirim ke WhatsApp atau aplikasi pesan lain.'**
  String get debtsReminderSheetSubtitle;

  /// No description provided for @debtsReminderCopy.
  ///
  /// In id, this message translates to:
  /// **'Salin Pesan'**
  String get debtsReminderCopy;

  /// No description provided for @debtsReminderShare.
  ///
  /// In id, this message translates to:
  /// **'Bagikan'**
  String get debtsReminderShare;

  /// No description provided for @debtsReminderCopied.
  ///
  /// In id, this message translates to:
  /// **'Pesan pengingat disalin'**
  String get debtsReminderCopied;

  /// No description provided for @debtsReminderGreeting.
  ///
  /// In id, this message translates to:
  /// **'Halo {customerName},'**
  String debtsReminderGreeting(String customerName);

  /// No description provided for @debtsReminderIntro.
  ///
  /// In id, this message translates to:
  /// **'Berikut informasi tagihan piutang yang masih berjalan di {storeName}:'**
  String debtsReminderIntro(String storeName);

  /// No description provided for @debtsReminderTotalLine.
  ///
  /// In id, this message translates to:
  /// **'Total Sisa Piutang: {amount}'**
  String debtsReminderTotalLine(String amount);

  /// No description provided for @debtsReminderMoreBills.
  ///
  /// In id, this message translates to:
  /// **'...dan {count} tagihan lainnya'**
  String debtsReminderMoreBills(int count);

  /// No description provided for @debtsReminderClosing.
  ///
  /// In id, this message translates to:
  /// **'Terima kasih atas perhatian dan kerja samanya.'**
  String get debtsReminderClosing;

  /// No description provided for @debtsPaySingleButton.
  ///
  /// In id, this message translates to:
  /// **'Terima Pembayaran'**
  String get debtsPaySingleButton;

  /// No description provided for @debtsPayTotalTitle.
  ///
  /// In id, this message translates to:
  /// **'Bayar Piutang Total'**
  String get debtsPayTotalTitle;

  /// No description provided for @debtsStatusPaid.
  ///
  /// In id, this message translates to:
  /// **'Lunas'**
  String get debtsStatusPaid;

  /// No description provided for @debtsStatusPartial.
  ///
  /// In id, this message translates to:
  /// **'Sebagian'**
  String get debtsStatusPartial;

  /// No description provided for @debtsStatusPending.
  ///
  /// In id, this message translates to:
  /// **'Belum Bayar'**
  String get debtsStatusPending;

  /// No description provided for @debtsAgeToday.
  ///
  /// In id, this message translates to:
  /// **'Hari ini'**
  String get debtsAgeToday;

  /// No description provided for @debtsAgeOneDay.
  ///
  /// In id, this message translates to:
  /// **'1 hari lalu'**
  String get debtsAgeOneDay;

  /// No description provided for @debtsAgeDays.
  ///
  /// In id, this message translates to:
  /// **'{days} hari lalu'**
  String debtsAgeDays(int days);

  /// No description provided for @debtsAlreadyPaid.
  ///
  /// In id, this message translates to:
  /// **'Sudah Dibayar'**
  String get debtsAlreadyPaid;

  /// No description provided for @debtsRemaining.
  ///
  /// In id, this message translates to:
  /// **'Sisa Hutang'**
  String get debtsRemaining;

  /// No description provided for @debtsPaymentAmountLabel.
  ///
  /// In id, this message translates to:
  /// **'Nominal Pembayaran (Rp)'**
  String get debtsPaymentAmountLabel;

  /// No description provided for @debtsNoteOptional.
  ///
  /// In id, this message translates to:
  /// **'Catatan (opsional)'**
  String get debtsNoteOptional;

  /// No description provided for @debtsFifoHint.
  ///
  /// In id, this message translates to:
  /// **'Pembayaran akan dialokasikan otomatis ke hutang paling lama terlebih dahulu.'**
  String get debtsFifoHint;

  /// No description provided for @debtsConfirmPay.
  ///
  /// In id, this message translates to:
  /// **'Konfirmasi Bayar'**
  String get debtsConfirmPay;

  /// No description provided for @debtsFilterAll.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get debtsFilterAll;

  /// No description provided for @debtsFilterActive.
  ///
  /// In id, this message translates to:
  /// **'Ada Hutang'**
  String get debtsFilterActive;

  /// No description provided for @debtsFilterPaid.
  ///
  /// In id, this message translates to:
  /// **'Lunas'**
  String get debtsFilterPaid;

  /// No description provided for @debtsDetailFilterUnpaid.
  ///
  /// In id, this message translates to:
  /// **'Belum Lunas ({count})'**
  String debtsDetailFilterUnpaid(int count);

  /// No description provided for @debtsDetailFilterPaid.
  ///
  /// In id, this message translates to:
  /// **'Lunas ({count})'**
  String debtsDetailFilterPaid(int count);

  /// No description provided for @debtsBillCount.
  ///
  /// In id, this message translates to:
  /// **'{count} tagihan'**
  String debtsBillCount(int count);

  /// No description provided for @debtsAgeShortDays.
  ///
  /// In id, this message translates to:
  /// **'{days} hr'**
  String debtsAgeShortDays(int days);

  /// No description provided for @debtsPhoneCopied.
  ///
  /// In id, this message translates to:
  /// **'No. HP disalin'**
  String get debtsPhoneCopied;

  /// No description provided for @debtsPaymentHistoryHeader.
  ///
  /// In id, this message translates to:
  /// **'Riwayat Pembayaran ({count})'**
  String debtsPaymentHistoryHeader(int count);

  /// No description provided for @debtsRemainingAfterPay.
  ///
  /// In id, this message translates to:
  /// **'Sisa setelah bayar'**
  String get debtsRemainingAfterPay;

  /// No description provided for @debtsWillBePaidOff.
  ///
  /// In id, this message translates to:
  /// **'Lunas!'**
  String get debtsWillBePaidOff;

  /// No description provided for @debtsClearFilter.
  ///
  /// In id, this message translates to:
  /// **'Reset Filter'**
  String get debtsClearFilter;

  /// No description provided for @debtsPaidOffSuccess.
  ///
  /// In id, this message translates to:
  /// **'Hutang lunas!'**
  String get debtsPaidOffSuccess;

  /// No description provided for @debtsPaymentRecorded.
  ///
  /// In id, this message translates to:
  /// **'Pembayaran dicatat'**
  String get debtsPaymentRecorded;

  /// No description provided for @debtsNoDebts.
  ///
  /// In id, this message translates to:
  /// **'Belum ada hutang'**
  String get debtsNoDebts;

  /// No description provided for @debtsTransactionLink.
  ///
  /// In id, this message translates to:
  /// **'Transaksi {txnId}'**
  String debtsTransactionLink(String txnId);

  /// No description provided for @debtsActiveCount.
  ///
  /// In id, this message translates to:
  /// **'{count} hutang aktif'**
  String debtsActiveCount(int count);

  /// No description provided for @debtsAmountInvalid.
  ///
  /// In id, this message translates to:
  /// **'Nominal harus lebih dari 0'**
  String get debtsAmountInvalid;

  /// No description provided for @debtsAmountExceeds.
  ///
  /// In id, this message translates to:
  /// **'Melebihi sisa hutang ({remaining})'**
  String debtsAmountExceeds(String remaining);

  /// No description provided for @settingsTitle.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan'**
  String get settingsTitle;

  /// No description provided for @settingsStoreGroupTitle.
  ///
  /// In id, this message translates to:
  /// **'Toko & Pembayaran'**
  String get settingsStoreGroupTitle;

  /// No description provided for @settingsHardwareGroupTitle.
  ///
  /// In id, this message translates to:
  /// **'Perangkat & Kasir'**
  String get settingsHardwareGroupTitle;

  /// No description provided for @settingsDataGroupTitle.
  ///
  /// In id, this message translates to:
  /// **'Cadangan Data'**
  String get settingsDataGroupTitle;

  /// No description provided for @settingsAccountSection.
  ///
  /// In id, this message translates to:
  /// **'Akun Cloud'**
  String get settingsAccountSection;

  /// No description provided for @settingsStoreInfoSection.
  ///
  /// In id, this message translates to:
  /// **'Informasi Toko'**
  String get settingsStoreInfoSection;

  /// No description provided for @settingsStoreInfoHint.
  ///
  /// In id, this message translates to:
  /// **'Tampil di bagian header struk pembayaran.'**
  String get settingsStoreInfoHint;

  /// No description provided for @settingsStoreNameLabel.
  ///
  /// In id, this message translates to:
  /// **'Nama Toko'**
  String get settingsStoreNameLabel;

  /// No description provided for @settingsStoreAddressLabel.
  ///
  /// In id, this message translates to:
  /// **'Alamat Toko'**
  String get settingsStoreAddressLabel;

  /// No description provided for @settingsStorePhoneLabel.
  ///
  /// In id, this message translates to:
  /// **'Nomor Telepon / WhatsApp'**
  String get settingsStorePhoneLabel;

  /// No description provided for @settingsSaveStoreInfo.
  ///
  /// In id, this message translates to:
  /// **'Simpan Informasi Toko'**
  String get settingsSaveStoreInfo;

  /// No description provided for @settingsStoreInfoSaved.
  ///
  /// In id, this message translates to:
  /// **'Informasi toko disimpan'**
  String get settingsStoreInfoSaved;

  /// No description provided for @settingsReceiptFooterSection.
  ///
  /// In id, this message translates to:
  /// **'Footer Struk'**
  String get settingsReceiptFooterSection;

  /// No description provided for @settingsReceiptFooterHint.
  ///
  /// In id, this message translates to:
  /// **'Tampil di bagian bawah struk.'**
  String get settingsReceiptFooterHint;

  /// No description provided for @settingsReceiptFooterSaved.
  ///
  /// In id, this message translates to:
  /// **'Footer struk disimpan'**
  String get settingsReceiptFooterSaved;

  /// No description provided for @settingsReceiptPreviewLabel.
  ///
  /// In id, this message translates to:
  /// **'Pratinjau Struk'**
  String get settingsReceiptPreviewLabel;

  /// No description provided for @settingsUseDefaultFooter.
  ///
  /// In id, this message translates to:
  /// **'Gunakan Default'**
  String get settingsUseDefaultFooter;

  /// No description provided for @settingsQrisSection.
  ///
  /// In id, this message translates to:
  /// **'Gambar QRIS'**
  String get settingsQrisSection;

  /// No description provided for @settingsQrisHint.
  ///
  /// In id, this message translates to:
  /// **'Pilih foto/gambar QRIS Anda. Disimpan di perangkat ini saja — tidak ikut backup.'**
  String get settingsQrisHint;

  /// No description provided for @settingsQrisUpload.
  ///
  /// In id, this message translates to:
  /// **'Pilih Gambar'**
  String get settingsQrisUpload;

  /// No description provided for @settingsQrisReplace.
  ///
  /// In id, this message translates to:
  /// **'Ganti Gambar'**
  String get settingsQrisReplace;

  /// No description provided for @settingsQrisActive.
  ///
  /// In id, this message translates to:
  /// **'Aktif'**
  String get settingsQrisActive;

  /// No description provided for @settingsQrisNotSet.
  ///
  /// In id, this message translates to:
  /// **'Belum diatur'**
  String get settingsQrisNotSet;

  /// No description provided for @settingsQrisDeleteConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus Gambar QRIS?'**
  String get settingsQrisDeleteConfirmTitle;

  /// No description provided for @settingsQrisDeleteConfirmBody.
  ///
  /// In id, this message translates to:
  /// **'Gambar QRIS tidak akan lagi tampil saat pembayaran QRIS di Kasir.'**
  String get settingsQrisDeleteConfirmBody;

  /// No description provided for @settingsQrisSaved.
  ///
  /// In id, this message translates to:
  /// **'Gambar QRIS disimpan'**
  String get settingsQrisSaved;

  /// No description provided for @settingsQrisDeleted.
  ///
  /// In id, this message translates to:
  /// **'Gambar QRIS dihapus'**
  String get settingsQrisDeleted;

  /// No description provided for @settingsBarcodeSection.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan Barcode'**
  String get settingsBarcodeSection;

  /// No description provided for @settingsBarcodeHint.
  ///
  /// In id, this message translates to:
  /// **'Tentukan perilaku saat barcode yang discan di Kasir belum terdaftar.'**
  String get settingsBarcodeHint;

  /// No description provided for @settingsBarcodePromptCreate.
  ///
  /// In id, this message translates to:
  /// **'Tampilkan form tambah produk'**
  String get settingsBarcodePromptCreate;

  /// No description provided for @settingsBarcodeReject.
  ///
  /// In id, this message translates to:
  /// **'Tolak & tampilkan peringatan'**
  String get settingsBarcodeReject;

  /// No description provided for @settingsBarcodeSaved.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan barcode disimpan'**
  String get settingsBarcodeSaved;

  /// No description provided for @settingsPrinterSection.
  ///
  /// In id, this message translates to:
  /// **'Printer Bluetooth'**
  String get settingsPrinterSection;

  /// No description provided for @settingsPrinterConnected.
  ///
  /// In id, this message translates to:
  /// **'Terhubung: {name}'**
  String settingsPrinterConnected(String name);

  /// No description provided for @settingsPrinterDisconnected.
  ///
  /// In id, this message translates to:
  /// **'Terputus: {name}'**
  String settingsPrinterDisconnected(String name);

  /// No description provided for @settingsPrinterNone.
  ///
  /// In id, this message translates to:
  /// **'Belum ada printer'**
  String get settingsPrinterNone;

  /// No description provided for @settingsPrinterScan.
  ///
  /// In id, this message translates to:
  /// **'Cari & Hubungkan'**
  String get settingsPrinterScan;

  /// No description provided for @settingsPrinterReconnect.
  ///
  /// In id, this message translates to:
  /// **'Hubungkan Kembali'**
  String get settingsPrinterReconnect;

  /// No description provided for @settingsPrinterConnecting.
  ///
  /// In id, this message translates to:
  /// **'Menghubungkan...'**
  String get settingsPrinterConnecting;

  /// No description provided for @settingsPrinterConnectSuccess.
  ///
  /// In id, this message translates to:
  /// **'Printer berhasil terhubung'**
  String get settingsPrinterConnectSuccess;

  /// No description provided for @settingsPrinterDisconnectSuccess.
  ///
  /// In id, this message translates to:
  /// **'Koneksi printer diputus'**
  String get settingsPrinterDisconnectSuccess;

  /// No description provided for @settingsPrinterDisconnect.
  ///
  /// In id, this message translates to:
  /// **'Putuskan'**
  String get settingsPrinterDisconnect;

  /// No description provided for @settingsPrinterTestPrint.
  ///
  /// In id, this message translates to:
  /// **'Tes Cetak'**
  String get settingsPrinterTestPrint;

  /// No description provided for @settingsPrinterPaperWidth.
  ///
  /// In id, this message translates to:
  /// **'Ukuran Kertas'**
  String get settingsPrinterPaperWidth;

  /// No description provided for @settingsPrinterPaper58.
  ///
  /// In id, this message translates to:
  /// **'58 mm (32 karakter)'**
  String get settingsPrinterPaper58;

  /// No description provided for @settingsPrinterPaper80.
  ///
  /// In id, this message translates to:
  /// **'80 mm (48 karakter)'**
  String get settingsPrinterPaper80;

  /// No description provided for @settingsPrinterSelectTitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih Printer Bluetooth'**
  String get settingsPrinterSelectTitle;

  /// No description provided for @settingsPrinterPairedHint.
  ///
  /// In id, this message translates to:
  /// **'Pastikan printer thermal sudah dipasangkan (paired) di pengaturan Bluetooth perangkat.'**
  String get settingsPrinterPairedHint;

  /// No description provided for @settingsPrinterNoDevices.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada perangkat Bluetooth ditemukan'**
  String get settingsPrinterNoDevices;

  /// No description provided for @settingsPrinterNotConnected.
  ///
  /// In id, this message translates to:
  /// **'Printer tidak terhubung.'**
  String get settingsPrinterNotConnected;

  /// No description provided for @settingsBackupSection.
  ///
  /// In id, this message translates to:
  /// **'Backup & Restore'**
  String get settingsBackupSection;

  /// No description provided for @settingsBackupReminderTitle.
  ///
  /// In id, this message translates to:
  /// **'Waktunya Backup Data!'**
  String get settingsBackupReminderTitle;

  /// No description provided for @settingsBackupReminderBody.
  ///
  /// In id, this message translates to:
  /// **'Sudah lebih dari seminggu (atau belum pernah) sejak backup terakhir. Cadangkan data Anda sekarang.'**
  String get settingsBackupReminderBody;

  /// No description provided for @settingsLastBackup.
  ///
  /// In id, this message translates to:
  /// **'Terakhir backup: {date}'**
  String settingsLastBackup(String date);

  /// No description provided for @settingsBackupCloud.
  ///
  /// In id, this message translates to:
  /// **'Backup ke Cloud'**
  String get settingsBackupCloud;

  /// No description provided for @settingsRestoreCloud.
  ///
  /// In id, this message translates to:
  /// **'Restore dari Cloud'**
  String get settingsRestoreCloud;

  /// No description provided for @settingsRestoreCloudSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Pulihkan data dari penyimpanan Cloud'**
  String get settingsRestoreCloudSubtitle;

  /// No description provided for @settingsExportLocal.
  ///
  /// In id, this message translates to:
  /// **'Export Lokal (.json.gz)'**
  String get settingsExportLocal;

  /// No description provided for @settingsExportLocalSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Simpan file cadangan ke perangkat'**
  String get settingsExportLocalSubtitle;

  /// No description provided for @settingsImportLocal.
  ///
  /// In id, this message translates to:
  /// **'Import Lokal (.json.gz)'**
  String get settingsImportLocal;

  /// No description provided for @settingsImportLocalSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Pulihkan data dari file .json.gz / .json'**
  String get settingsImportLocalSubtitle;

  /// No description provided for @settingsBackupCloudSuccess.
  ///
  /// In id, this message translates to:
  /// **'Backup berhasil diunggah ke Cloud'**
  String get settingsBackupCloudSuccess;

  /// No description provided for @settingsExportLocalSuccess.
  ///
  /// In id, this message translates to:
  /// **'Backup lokal berhasil dibuat'**
  String get settingsExportLocalSuccess;

  /// No description provided for @settingsRestoreSuccess.
  ///
  /// In id, this message translates to:
  /// **'Restore data berhasil!'**
  String get settingsRestoreSuccess;

  /// No description provided for @settingsConfirmRestoreTitle.
  ///
  /// In id, this message translates to:
  /// **'Konfirmasi Restore'**
  String get settingsConfirmRestoreTitle;

  /// No description provided for @settingsConfirmRestoreBody.
  ///
  /// In id, this message translates to:
  /// **'Restore akan MENGGANTI SEMUA DATA saat ini dengan isi backup. Lanjutkan?'**
  String get settingsConfirmRestoreBody;

  /// No description provided for @settingsConfirmRestoreButton.
  ///
  /// In id, this message translates to:
  /// **'Ya, Restore'**
  String get settingsConfirmRestoreButton;

  /// No description provided for @settingsCloudBackupsTitle.
  ///
  /// In id, this message translates to:
  /// **'Daftar Backup Cloud'**
  String get settingsCloudBackupsTitle;

  /// No description provided for @settingsCloudBackupsEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada backup di Cloud'**
  String get settingsCloudBackupsEmpty;

  /// No description provided for @settingsCloudBackupsLoadFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal memuat daftar backup Cloud'**
  String get settingsCloudBackupsLoadFailed;

  /// No description provided for @settingsBackupProgressCloudUpload.
  ///
  /// In id, this message translates to:
  /// **'Mengunggah backup ke Cloud...'**
  String get settingsBackupProgressCloudUpload;

  /// No description provided for @settingsBackupProgressCloudRestore.
  ///
  /// In id, this message translates to:
  /// **'Mengunduh & memulihkan dari Cloud...'**
  String get settingsBackupProgressCloudRestore;

  /// No description provided for @settingsBackupProgressLocalExport.
  ///
  /// In id, this message translates to:
  /// **'Menyiapkan file backup lokal...'**
  String get settingsBackupProgressLocalExport;

  /// No description provided for @settingsBackupProgressLocalImport.
  ///
  /// In id, this message translates to:
  /// **'Memulihkan data dari file backup...'**
  String get settingsBackupProgressLocalImport;

  /// No description provided for @settingsBackupProgressHint.
  ///
  /// In id, this message translates to:
  /// **'Mohon tunggu dan jangan tutup aplikasi hingga proses selesai.'**
  String get settingsBackupProgressHint;

  /// No description provided for @settingsDangerZone.
  ///
  /// In id, this message translates to:
  /// **'Zona Bahaya'**
  String get settingsDangerZone;

  /// No description provided for @settingsClearAllData.
  ///
  /// In id, this message translates to:
  /// **'Hapus Semua Data'**
  String get settingsClearAllData;

  /// No description provided for @settingsClearAllBody.
  ///
  /// In id, this message translates to:
  /// **'Tindakan ini akan menghapus seluruh data produk, kategori, riwayat transaksi, piutang, dan pengaturan. Aksi ini tidak bisa dibatalkan.'**
  String get settingsClearAllBody;

  /// No description provided for @settingsClearAllConfirm.
  ///
  /// In id, this message translates to:
  /// **'Ya, Hapus Semua'**
  String get settingsClearAllConfirm;

  /// No description provided for @settingsClearAllDone.
  ///
  /// In id, this message translates to:
  /// **'Semua data dihapus'**
  String get settingsClearAllDone;

  /// No description provided for @errorGeneric.
  ///
  /// In id, this message translates to:
  /// **'Terjadi kesalahan: {message}'**
  String errorGeneric(String message);

  /// No description provided for @errorDatabase.
  ///
  /// In id, this message translates to:
  /// **'Kesalahan database lokal.'**
  String get errorDatabase;

  /// No description provided for @errorNetworkOffline.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada koneksi internet.'**
  String get errorNetworkOffline;

  /// No description provided for @errorBluetoothPermission.
  ///
  /// In id, this message translates to:
  /// **'Izin Bluetooth diperlukan untuk mencetak struk.'**
  String get errorBluetoothPermission;

  /// No description provided for @errorBluetoothUnavailable.
  ///
  /// In id, this message translates to:
  /// **'Bluetooth tidak aktif atau tidak tersedia.'**
  String get errorBluetoothUnavailable;

  /// No description provided for @errorInvalidBackupFormat.
  ///
  /// In id, this message translates to:
  /// **'Format file backup tidak valid.'**
  String get errorInvalidBackupFormat;

  /// No description provided for @scannerTitle.
  ///
  /// In id, this message translates to:
  /// **'Scan Barcode'**
  String get scannerTitle;

  /// No description provided for @scannerHint.
  ///
  /// In id, this message translates to:
  /// **'Arahkan kamera ke barcode produk'**
  String get scannerHint;

  /// No description provided for @scannerCameraTooltip.
  ///
  /// In id, this message translates to:
  /// **'Scan dengan kamera'**
  String get scannerCameraTooltip;

  /// No description provided for @scannerToggleTorch.
  ///
  /// In id, this message translates to:
  /// **'Lampu kilat'**
  String get scannerToggleTorch;

  /// No description provided for @scannerSwitchCamera.
  ///
  /// In id, this message translates to:
  /// **'Ganti kamera'**
  String get scannerSwitchCamera;

  /// No description provided for @scannerPermissionDenied.
  ///
  /// In id, this message translates to:
  /// **'Izin kamera ditolak. Aktifkan izin kamera di pengaturan perangkat untuk memindai barcode.'**
  String get scannerPermissionDenied;

  /// No description provided for @scannerUnavailable.
  ///
  /// In id, this message translates to:
  /// **'Kamera tidak tersedia pada perangkat ini.'**
  String get scannerUnavailable;

  /// No description provided for @scannerErrorGeneric.
  ///
  /// In id, this message translates to:
  /// **'Tidak dapat memulai kamera. Coba lagi atau ketik barcode secara manual.'**
  String get scannerErrorGeneric;

  /// No description provided for @scannerTypeManually.
  ///
  /// In id, this message translates to:
  /// **'Ketik Manual'**
  String get scannerTypeManually;

  /// No description provided for @settingsPrinterAutoPrint.
  ///
  /// In id, this message translates to:
  /// **'Cetak Struk Otomatis'**
  String get settingsPrinterAutoPrint;

  /// No description provided for @settingsPrinterAutoPrintHint.
  ///
  /// In id, this message translates to:
  /// **'Langsung cetak saat checkout selesai jika printer Bluetooth terhubung.'**
  String get settingsPrinterAutoPrintHint;

  /// No description provided for @settingsPrinterAutoPrintOn.
  ///
  /// In id, this message translates to:
  /// **'Otomatis'**
  String get settingsPrinterAutoPrintOn;

  /// No description provided for @debtReceiptTitle.
  ///
  /// In id, this message translates to:
  /// **'Bukti Pembayaran Piutang'**
  String get debtReceiptTitle;

  /// No description provided for @debtReceiptShareButton.
  ///
  /// In id, this message translates to:
  /// **'Bagikan'**
  String get debtReceiptShareButton;

  /// No description provided for @debtReceiptPrintButton.
  ///
  /// In id, this message translates to:
  /// **'Cetak'**
  String get debtReceiptPrintButton;

  /// No description provided for @debtReceiptPaidAmount.
  ///
  /// In id, this message translates to:
  /// **'Jumlah Dibayar'**
  String get debtReceiptPaidAmount;

  /// No description provided for @debtReceiptRemaining.
  ///
  /// In id, this message translates to:
  /// **'Sisa Hutang'**
  String get debtReceiptRemaining;

  /// No description provided for @debtReceiptPaidOff.
  ///
  /// In id, this message translates to:
  /// **'LUNAS'**
  String get debtReceiptPaidOff;

  /// No description provided for @debtReceiptShareHeader.
  ///
  /// In id, this message translates to:
  /// **'BUKTI PEMBAYARAN PIUTANG'**
  String get debtReceiptShareHeader;

  /// No description provided for @debtReceiptShareFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal membagikan bukti pembayaran'**
  String get debtReceiptShareFailed;

  /// No description provided for @debtsViewPaymentReceipt.
  ///
  /// In id, this message translates to:
  /// **'Bukti'**
  String get debtsViewPaymentReceipt;

  /// No description provided for @exportCsvButton.
  ///
  /// In id, this message translates to:
  /// **'Export CSV'**
  String get exportCsvButton;

  /// No description provided for @exportSalesCsvTooltip.
  ///
  /// In id, this message translates to:
  /// **'Export laporan penjualan (.csv)'**
  String get exportSalesCsvTooltip;

  /// No description provided for @exportInventoryCsvTooltip.
  ///
  /// In id, this message translates to:
  /// **'Export daftar stok produk (.csv)'**
  String get exportInventoryCsvTooltip;

  /// No description provided for @exportCsvEmpty.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada data untuk diekspor'**
  String get exportCsvEmpty;

  /// No description provided for @exportCsvSuccess.
  ///
  /// In id, this message translates to:
  /// **'File CSV siap dibagikan'**
  String get exportCsvSuccess;

  /// No description provided for @exportCsvFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal membuat file CSV'**
  String get exportCsvFailed;

  /// No description provided for @debtsEditCustomerTitle.
  ///
  /// In id, this message translates to:
  /// **'Edit Pelanggan'**
  String get debtsEditCustomerTitle;

  /// No description provided for @debtsCustomerUpdated.
  ///
  /// In id, this message translates to:
  /// **'Data pelanggan diperbarui'**
  String get debtsCustomerUpdated;

  /// No description provided for @debtsCustomerDeleted.
  ///
  /// In id, this message translates to:
  /// **'Pelanggan dihapus'**
  String get debtsCustomerDeleted;

  /// No description provided for @debtsDeleteCustomerTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus Pelanggan'**
  String get debtsDeleteCustomerTitle;

  /// No description provided for @debtsDeleteCustomerConfirm.
  ///
  /// In id, this message translates to:
  /// **'Hapus pelanggan \"{name}\"?'**
  String debtsDeleteCustomerConfirm(String name);

  /// No description provided for @debtsDeleteCustomerBlocked.
  ///
  /// In id, this message translates to:
  /// **'Tidak bisa hapus: pelanggan masih memiliki {count} catatan hutang'**
  String debtsDeleteCustomerBlocked(int count);

  /// No description provided for @lanSyncSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'Sinkronisasi Wi-Fi'**
  String get lanSyncSectionTitle;

  /// No description provided for @lanSyncSheetSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Hubungkan beberapa perangkat kasir di jaringan Wi-Fi yang sama tanpa internet.'**
  String get lanSyncSheetSubtitle;

  /// No description provided for @lanSyncRoleStandalone.
  ///
  /// In id, this message translates to:
  /// **'Mandiri'**
  String get lanSyncRoleStandalone;

  /// No description provided for @lanSyncRoleHost.
  ///
  /// In id, this message translates to:
  /// **'Kasir Utama'**
  String get lanSyncRoleHost;

  /// No description provided for @lanSyncRoleClient.
  ///
  /// In id, this message translates to:
  /// **'Kasir Pembantu'**
  String get lanSyncRoleClient;

  /// No description provided for @lanSyncStatusOff.
  ///
  /// In id, this message translates to:
  /// **'Nonaktif'**
  String get lanSyncStatusOff;

  /// No description provided for @lanSyncStatusHosting.
  ///
  /// In id, this message translates to:
  /// **'Host · {count} Kasir'**
  String lanSyncStatusHosting(int count);

  /// No description provided for @lanSyncStatusConnected.
  ///
  /// In id, this message translates to:
  /// **'Terhubung'**
  String get lanSyncStatusConnected;

  /// No description provided for @lanSyncStatusSyncing.
  ///
  /// In id, this message translates to:
  /// **'Menyinkronkan...'**
  String get lanSyncStatusSyncing;

  /// No description provided for @lanSyncStatusOffline.
  ///
  /// In id, this message translates to:
  /// **'Offline'**
  String get lanSyncStatusOffline;

  /// No description provided for @lanSyncStatusOfflinePending.
  ///
  /// In id, this message translates to:
  /// **'Offline · {count} antre'**
  String lanSyncStatusOfflinePending(int count);

  /// No description provided for @lanSyncStartHost.
  ///
  /// In id, this message translates to:
  /// **'Aktifkan Kasir Utama'**
  String get lanSyncStartHost;

  /// No description provided for @lanSyncHostStarted.
  ///
  /// In id, this message translates to:
  /// **'Kasir Utama Wi-Fi aktif'**
  String get lanSyncHostStarted;

  /// No description provided for @lanSyncHostAddressLabel.
  ///
  /// In id, this message translates to:
  /// **'Alamat LAN'**
  String get lanSyncHostAddressLabel;

  /// No description provided for @lanSyncPairingQrHint.
  ///
  /// In id, this message translates to:
  /// **'Scan QR ini dari HP Kasir Pembantu untuk pairing & menyalin data toko.'**
  String get lanSyncPairingQrHint;

  /// No description provided for @lanSyncRefreshQr.
  ///
  /// In id, this message translates to:
  /// **'Perbarui QR'**
  String get lanSyncRefreshQr;

  /// No description provided for @lanSyncPairedDevicesTitle.
  ///
  /// In id, this message translates to:
  /// **'Perangkat Terhubung ({count})'**
  String lanSyncPairedDevicesTitle(int count);

  /// No description provided for @lanSyncNoPairedDevices.
  ///
  /// In id, this message translates to:
  /// **'Belum ada perangkat Kasir Pembantu yang terhubung.'**
  String get lanSyncNoPairedDevices;

  /// No description provided for @lanSyncRevokeDevice.
  ///
  /// In id, this message translates to:
  /// **'Putuskan'**
  String get lanSyncRevokeDevice;

  /// No description provided for @lanSyncRevokeConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Putuskan Perangkat?'**
  String get lanSyncRevokeConfirmTitle;

  /// No description provided for @lanSyncRevokeConfirmBody.
  ///
  /// In id, this message translates to:
  /// **'Perangkat \"{name}\" tidak akan bisa menyinkronkan data lagi sampai pairing ulang.'**
  String lanSyncRevokeConfirmBody(String name);

  /// No description provided for @lanSyncPeerRevoked.
  ///
  /// In id, this message translates to:
  /// **'Akses perangkat dicabut'**
  String get lanSyncPeerRevoked;

  /// No description provided for @lanSyncBatteryHint.
  ///
  /// In id, this message translates to:
  /// **'Agar Host tetap aktif saat layar dikunci, matikan pembatasan baterai untuk Kasira.'**
  String get lanSyncBatteryHint;

  /// No description provided for @lanSyncBatteryButton.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan Baterai'**
  String get lanSyncBatteryButton;

  /// No description provided for @lanSyncScanQrToPair.
  ///
  /// In id, this message translates to:
  /// **'Scan QR Kasir Utama'**
  String get lanSyncScanQrToPair;

  /// No description provided for @lanSyncClientPairHint.
  ///
  /// In id, this message translates to:
  /// **'Scan QR dari Kasir Utama di Wi-Fi yang sama. Kasir Pembantu berjalan dalam Mode Kasir Saja.'**
  String get lanSyncClientPairHint;

  /// No description provided for @lanSyncPairedSuccess.
  ///
  /// In id, this message translates to:
  /// **'Berhasil terhubung ke Kasir Utama!'**
  String get lanSyncPairedSuccess;

  /// No description provided for @lanSyncSyncedSuccess.
  ///
  /// In id, this message translates to:
  /// **'Sinkronisasi selesai'**
  String get lanSyncSyncedSuccess;

  /// No description provided for @lanSyncSyncNow.
  ///
  /// In id, this message translates to:
  /// **'Sinkronkan Sekarang'**
  String get lanSyncSyncNow;

  /// No description provided for @lanSyncPendingCount.
  ///
  /// In id, this message translates to:
  /// **'{count} transaksi menunggu sinkronisasi'**
  String lanSyncPendingCount(int count);

  /// No description provided for @lanSyncAllSynced.
  ///
  /// In id, this message translates to:
  /// **'Semua data sudah tersinkronisasi'**
  String get lanSyncAllSynced;

  /// No description provided for @lanSyncHostPrinterReady.
  ///
  /// In id, this message translates to:
  /// **'Printer Host siap ({name})'**
  String lanSyncHostPrinterReady(String name);

  /// No description provided for @lanSyncHostPrinterUnavailable.
  ///
  /// In id, this message translates to:
  /// **'Printer Host belum terhubung'**
  String get lanSyncHostPrinterUnavailable;

  /// No description provided for @lanSyncSwitchStandalone.
  ///
  /// In id, this message translates to:
  /// **'Matikan Sinkronisasi (Mandiri)'**
  String get lanSyncSwitchStandalone;

  /// No description provided for @lanSyncSwitchedStandalone.
  ///
  /// In id, this message translates to:
  /// **'Beralih ke mode Mandiri'**
  String get lanSyncSwitchedStandalone;

  /// No description provided for @lanSyncReadOnlyBanner.
  ///
  /// In id, this message translates to:
  /// **'Mode Kasir Saja — katalog & stok dikelola oleh Kasir Utama'**
  String get lanSyncReadOnlyBanner;

  /// No description provided for @lanSyncDeviceNameLabel.
  ///
  /// In id, this message translates to:
  /// **'Nama Perangkat'**
  String get lanSyncDeviceNameLabel;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
