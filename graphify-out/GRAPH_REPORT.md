# Graph Report - pos-app-mobile  (2026-12-21)

## Corpus Check
- 346 files · ~165,511 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 5054 nodes · 7839 edges · 145 communities (140 shown, 2 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- Community 0
- Community 1
- Community 2
- Community 3
- Community 4
- Community 5
- Community 6
- Community 7
- Community 8
- Community 9
- Community 10
- Community 11
- Community 12
- Community 13
- Community 14
- Community 15
- Community 16
- Community 17
- Community 18
- Community 19
- Community 20
- Community 21
- Community 22
- Community 23
- Community 24
- Community 25
- Community 26
- Community 27
- Community 28
- Community 29
- Community 30
- Community 31
- Community 32
- Community 33
- Community 34
- Community 35
- Community 36
- Community 37
- Community 38
- Community 39
- Community 40
- Community 41
- Community 42
- Community 43
- Community 44
- Community 45
- Community 46
- Community 47
- Community 48
- Community 49
- Community 50
- Community 51
- Community 52
- Community 53
- Community 54
- Community 55
- Community 56
- Community 57
- Community 58
- Community 59
- Community 60
- Community 61
- Community 62
- Community 63
- Community 64
- Community 65
- Community 66
- Community 67
- Community 68
- Community 69
- Community 70
- Community 71
- Community 72
- Community 73
- Community 74
- Community 75
- Community 76
- Community 77
- Community 78
- Community 79
- Community 80
- Community 81
- Community 82
- Community 83
- Community 84
- Community 85
- Community 86
- Community 87
- Community 88
- Community 89
- Community 90
- Community 91
- Community 92
- Community 93
- Community 94
- Community 95
- Community 96
- Community 97
- Community 98
- Community 99
- Community 100
- Community 101
- Community 102
- Community 103
- Community 104
- Community 105
- Community 106
- Community 107
- Community 108
- Community 109
- Community 110
- Community 111
- Community 112
- Community 113
- Community 114
- Community 115
- Community 116
- Community 117
- Community 118
- Community 119
- Community 120
- Community 121
- Community 122
- Community 123
- Community 124
- Community 125
- Community 126
- Community 127
- Community 128
- Community 129
- Community 130
- Community 131
- Community 132
- Community 133
- Community 134
- Community 135
- Community 136
- Community 137
- Community 138
- Community 139
- Community 140
- Community 141

## God Nodes (most connected - your core abstractions)
1. `PrinterBloc` - 55 edges
2. `CartBloc` - 52 edges
3. `SettingsBloc` - 40 edges
4. `DebtsBloc` - 38 edges
5. `LanSyncBloc` - 36 edges
6. `ProductsBloc` - 36 edges
7. `CheckoutBloc` - 33 edges
8. `CategoriesBloc` - 31 edges
9. `CatalogBloc` - 27 edges
10. `HistoryBloc` - 26 edges

## Surprising Connections (you probably didn't know these)
- `_FakeSecureStorage` --implements--> `SecureStorageService`  [EXTRACTED]
  test/features/lan_sync/lan_sync_engine_test.dart → lib/core/security/secure_storage_service.dart
- `main` --calls--> `BackupCloudListRequested`  [EXTRACTED]
  test/features/settings/settings_page_test.dart → lib/features/backup/presentation/bloc/backup_event.dart
- `main` --calls--> `CartItemQuantityUpdated`  [EXTRACTED]
  test/features/cashier/cart_payment_panel_test.dart → lib/features/cashier/presentation/bloc/cart_event.dart
- `main` --calls--> `CartItemRemoved`  [EXTRACTED]
  test/features/cashier/cart_payment_panel_test.dart → lib/features/cashier/presentation/bloc/cart_event.dart
- `main` --calls--> `CartItemRestored`  [EXTRACTED]
  test/features/cashier/cart_payment_panel_test.dart → lib/features/cashier/presentation/bloc/cart_event.dart

## Import Cycles
- None detected.

## Communities (145 total, 2 thin omitted)

### Community 0 - "Community 0"
Cohesion: 0.00
Nodes (482): app_localizations_en.dart, app_localizations_id.dart, class, appTitle, authContinueOfflineDemo, authSignInFailed, authSignInGoogle, authSignInHuawei (+474 more)

### Community 1 - "Community 1"
Cohesion: 0.00
Nodes (470): app_localizations.dart, appTitle, authContinueOfflineDemo, authSignInFailed, authSignInGoogle, authSignInHuawei, authSignOut, authSignOutConfirm (+462 more)

### Community 2 - "Community 2"
Cohesion: 0.00
Nodes (469): appTitle, authContinueOfflineDemo, authSignInFailed, authSignInGoogle, authSignInHuawei, authSignOut, authSignOutConfirm, authSubtitle (+461 more)

### Community 3 - "Community 3"
Cohesion: 0.01
Nodes (168): class StockMovementRow extends, class TransactionItemRow extends, ColumnFilters, ColumnOrderings, GeneratedColumn, GeneratedDatabase, Index, Iterable (+160 more)

### Community 4 - "Community 4"
Cohesion: 0.04
Nodes (69): ../../domain/repositories/lan_sync_repository.dart, LanSyncConnectionStatus get, didChangeAppLifecycleState, close, LanSyncBloc, _onHostPrinterUpdated, _onManualSync, _onOpenBatterySettings (+61 more)

### Community 5 - "Community 5"
Cohesion: 0.03
Nodes (61): _applier, _attachDbWatchers, _attachPeersWatcher, _autoSyncDebounce, _cachedPeerToken, _cachedStoreKey, _clientWs, _connectClientWebSocket (+53 more)

### Community 6 - "Community 6"
Cohesion: 0.04
Nodes (56): PairingPayload, LanSyncRuntimeSnapshot, _MockCashierRepository, _MockCatalogBloc, _MockCategoriesBloc, _MockDebtsBloc, _MockHistoryBloc, _MockProductsBloc (+48 more)

### Community 7 - "Community 7"
Cohesion: 0.03
Nodes (57): baseContentMaxWidth, baseDialogMaxWidth, baseGridMinTileWidth, baseHorizontalPadding, baseNavigationRailWidth, baseSheetMaxWidth, baseSplitMasterWidth, build (+49 more)

### Community 8 - "Community 8"
Cohesion: 0.04
Nodes (56): _changesSub, close, _debtsSub, _ensureWatchingChanges, _generation, _loadPageAndOverview, _onBulkFifoPayment, _onCustomerCreated (+48 more)

### Community 9 - "Community 9"
Cohesion: 0.04
Nodes (54): BoolColumn get, ../../../features/lan_sync/data/services/hlc_clock.dart, IntColumn get, ackedAt, amount, barcode, categoryId, change (+46 more)

### Community 10 - "Community 10"
Cohesion: 0.04
Nodes (53): Completer, ../../domain/entities/history_entry.dart, _cashierRepository, _changesSub, close, _debtRepository, _ensureWatchingChanges, _generation (+45 more)

### Community 11 - "Community 11"
Cohesion: 0.05
Nodes (50): AppScreenScope, _BarcodeModeToggleButton, CashierTopHeader, _CategoryPill, FloatingPhoneCartBar, DuplicateBarcodePickerDialog, HeldCartsDialog, QrisPaymentDialog (+42 more)

### Community 12 - "Community 12"
Cohesion: 0.07
Nodes (47): ../../domain/repositories/auth_repository.dart, ../error/failures.dart, ../../l10n/generated/app_localizations.dart, FailureLocalization, toLocalizedMessage, AuthFailure, BackupFailure, BluetoothPermissionFailure (+39 more)

### Community 13 - "Community 13"
Cohesion: 0.05
Nodes (48): _backupReminderSub, close, _onAutoPrintToggled, _onBarcodeSaved, _onClearAllData, _onFooterSaved, _onNeedsBackupUpdated, _onQrisCleared (+40 more)

### Community 14 - "Community 14"
Cohesion: 0.05
Nodes (46): ../bloc/printer_bloc.dart, ../../../../core/widgets/app_empty_state.dart, ../../../../core/widgets/app_sheet_header.dart, ../../../../core/widgets/app_status_badge.dart, build, device, isConnecting, isCurrent (+38 more)

### Community 15 - "Community 15"
Cohesion: 0.07
Nodes (39): _, @DriftDatabase, Icon, AppDatabase, ProductRepositoryImpl, package:flutter_test/flutter_test.dart, package:pos_app_mobile/core/constants/app_breakpoints.dart, package:pos_app_mobile/core/constants/app_constants.dart (+31 more)

### Community 16 - "Community 16"
Cohesion: 0.05
Nodes (44): ../bloc/cart_bloc.dart, ../bloc/catalog_bloc.dart, ../bloc/checkout_bloc.dart, cart_payment_sections.dart, ../../../debts/domain/repositories/debt_repository.dart, ../../domain/entities/cart_item.dart, BarcodeScannerInvoker, CheckoutStep (+36 more)

### Community 17 - "Community 17"
Cohesion: 0.04
Nodes (45): cash,
  qris,, actualCashCounted, address, amount, bestSeller, cashCount, cashRevenue, cashVariance (+37 more)

### Community 18 - "Community 18"
Cohesion: 0.05
Nodes (43): _changesSub, close, _ensureWatchingChanges, fetchProductsForExport, fetchStockMovements, _generation, _loadFirstPage, _onCreated (+35 more)

### Community 19 - "Community 19"
Cohesion: 0.14
Nodes (36): package:bloc_test/bloc_test.dart, package:easy_thermal_printer/easy_thermal_printer.dart, package:flutter_bloc/flutter_bloc.dart, package:intl/date_symbol_data_local.dart, package:material_ui/material_ui.dart, package:pos_app_mobile/app/shell/navigation_badge_cubit.dart, package:pos_app_mobile/core/database/app_database.dart, package:pos_app_mobile/core/export/pos_csv_exporter.dart (+28 more)

### Community 20 - "Community 20"
Cohesion: 0.05
Nodes (40): ../../../../core/database/app_database.dart, dart:isolate, ../../../debts/domain/entities/customer.dart, BackupInteropMapper, buildAndEncodeGzipInIsolate, buildWebV1Envelope, decodeBackupInIsolate, decodeBackupSync (+32 more)

### Community 21 - "Community 21"
Cohesion: 0.05
Nodes (42): customerUpsert,
  customerDelete,
  saleBundle,
  voidTxn,, client, copyWith, debtPayment, deviceId, deviceName, encodeQr, entitySyncId (+34 more)

### Community 22 - "Community 22"
Cohesion: 0.05
Nodes (40): dart:collection, HttpServer?, _applier, _authenticatePeer, broadcastTick, connectedClientCount, _db, disconnectPeerSocket (+32 more)

### Community 23 - "Community 23"
Cohesion: 0.05
Nodes (40): ../../../lan_sync/domain/repositories/lan_sync_repository.dart, LanSyncRepositoryImpl, LanSyncRepository, close, _connectionSub, _lanSyncRepository, _onConnectionChanged, _onConnectRequested (+32 more)

### Community 24 - "Community 24"
Cohesion: 0.05
Nodes (40): close, _heldSub, _onCleared, _onCustomItemAdded, _onHeld, _onHeldCartsUpdated, _onHeldDeleted, _onItemRemoved (+32 more)

### Community 25 - "Community 25"
Cohesion: 0.05
Nodes (40): _changesSub, close, _ensureWatchingChanges, _generation, _lastScannedAt, _lastScannedCode, _loadFirstPage, _onBarcodeSubmitted (+32 more)

### Community 26 - "Community 26"
Cohesion: 0.06
Nodes (39): ../../../../core/widgets/app_surface_card.dart, PosMobileApp, CategoryAndWholesaleBar, barcode, build, _createAndSelect, createState, CustomerPickerDialog (+31 more)

### Community 27 - "Community 27"
Cohesion: 0.06
Nodes (37): ../../../auth/domain/entities/auth_account.dart, ../../../backup/domain/entities/cloud_backup_item.dart, ../../../backup/presentation/bloc/backup_bloc.dart, ../bloc/settings_bloc.dart, ../../../../core/widgets/app_grouped_list.dart, ../../domain/entities/app_settings.dart, ../../../lan_sync/presentation/bloc/lan_sync_bloc.dart, PrinterPaperWidth (+29 more)

### Community 28 - "Community 28"
Cohesion: 0.06
Nodes (35): ../bloc/auth_bloc.dart, ../bloc/categories_bloc.dart, ../../../../core/error/failure_l10n.dart, ../../../../core/extensions/context_extensions.dart, ../../../../core/widgets/app_confirm_dialog.dart, ../../../../core/widgets/app_toast.dart, ../../../../core/widgets/barcode_scanner_sheet.dart, ../../../../core/widgets/kasira_brand_mark.dart (+27 more)

### Community 29 - "Community 29"
Cohesion: 0.06
Nodes (36): ../../../../core/security/secure_storage_service.dart, dart:convert, dart:math, ../../domain/entities/auth_account.dart, FlutterSecureStorage, _cache, _dbKeyStorageKey, deleteKey (+28 more)

### Community 30 - "Community 30"
Cohesion: 0.06
Nodes (35): AppRadius, AppShadows, AppSpacing, AppTypography, body, bodyMedium, bodyMuted, displayAmount (+27 more)

### Community 31 - "Community 31"
Cohesion: 0.06
Nodes (35): color, copyPhone, createState, _CustomerMenuAction, debt, DebtDetailPane, DebtDetailPaneMixin, _DebtDetailPaneState (+27 more)

### Community 32 - "Community 32"
Cohesion: 0.06
Nodes (33): dart:ui, ../../features/cashier/domain/entities/cart_item.dart, ../../features/debts/domain/entities/customer.dart, ../../features/printer/domain/entities/printer_device.dart, ../../features/products/domain/entities/product.dart, ../formatting/formatters.dart, buildInventoryCsv, buildInventoryCsvInIsolate (+25 more)

### Community 33 - "Community 33"
Cohesion: 0.07
Nodes (34): DateTime get, Equatable, HeldCart, TransactionRecord, Debt, DebtPaymentRecord, ReceivablesOverview, bestSeller (+26 more)

### Community 34 - "Community 34"
Cohesion: 0.06
Nodes (33): ../entities/lan_sync_models.dart, LanSyncRole get, LanSyncRuntimeSnapshot get, LanSyncConnectionStatus, canPrintViaHost, config, connectedPeerCount, copyWith (+25 more)

### Community 35 - "Community 35"
Cohesion: 0.06
Nodes (33): Fake, ReceiptData, StoreProfile, package:drift/native.dart, package:pos_app_mobile/core/security/secure_storage_service.dart, package:pos_app_mobile/features/categories/data/repositories/category_repository_impl.dart, package:pos_app_mobile/features/lan_sync/data/mappers/sync_op_applier.dart, package:pos_app_mobile/features/lan_sync/data/mappers/sync_snapshot_codec.dart (+25 more)

### Community 36 - "Community 36"
Cohesion: 0.09
Nodes (32): ../../../auth/presentation/bloc/auth_bloc.dart, ../../../backup/presentation/widgets/backup_progress_dialog.dart, Bloc, ../../../lan_sync/presentation/widgets/lan_sync_settings_sheet.dart, SettingsBloc, _backupProgressRoute, confirmClearAll, _dismissBackupProgressOverlay (+24 more)

### Community 37 - "Community 37"
Cohesion: 0.06
Nodes (32): assets, assets_for_linking, dependencies, status, timestamp, /Users/robbysuryapratama/.pub-cache/hosted/pub.dev/objective_c-9.5.0/src/ffi.h, /Users/robbysuryapratama/.pub-cache/hosted/pub.dev/objective_c-9.5.0/src/foundation.h, /Users/robbysuryapratama/.pub-cache/hosted/pub.dev/objective_c-9.5.0/src/include/analyze_snapshot_api.h (+24 more)

### Community 38 - "Community 38"
Cohesion: 0.07
Nodes (32): active, BarcodeScannerSheet, BarcodeScannerSheetMixin, _BarcodeScannerSheetState, build, cameraBuilder, completeWithCode, controller (+24 more)

### Community 39 - "Community 39"
Cohesion: 0.06
Nodes (31): activeCustomerCount, ageInDays, ageProgress, ageSeverity, amount, createdAt, CustomerDebtFilter, customerId (+23 more)

### Community 40 - "Community 40"
Cohesion: 0.07
Nodes (29): ../../../auth/domain/repositories/auth_repository.dart, ../../../../core/network/authenticated_http_client.dart, ../datasources/cloud_backup_datasource.dart, ../../domain/entities/cloud_backup_item.dart, ../../domain/repositories/backup_repository.dart, appId, _baseUrl, CloudBackupDataSource (+21 more)

### Community 41 - "Community 41"
Cohesion: 0.06
Nodes (30): AppColors, background, border, borderStrong, danger, dangerBorder, dangerSoft, divider (+22 more)

### Community 42 - "Community 42"
Cohesion: 0.07
Nodes (29): ../../../categories/presentation/pages/categories_page.dart, accentColor, accentSoftColor, categoryLabel, count, createState, isFirst, isLast (+21 more)

### Community 43 - "Community 43"
Cohesion: 0.07
Nodes (29): ../../../categories/presentation/widgets/category_picker_sheet.dart, _barcodeController, build, _buildFormFields, categories, _categoryIdNotifier, clearBarcodeOnInit, createState (+21 more)

### Community 44 - "Community 44"
Cohesion: 0.07
Nodes (29): ChangeNotifier, ../../features/auth/presentation/pages/auth_page.dart, ../../features/backup/presentation/bloc/backup_bloc.dart, ../../features/cashier/domain/repositories/cashier_repository.dart, ../../features/cashier/presentation/bloc/catalog_bloc.dart, ../../features/cashier/presentation/bloc/checkout_bloc.dart, ../../features/cashier/presentation/pages/cashier_page.dart, ../../features/categories/presentation/pages/categories_page.dart (+21 more)

### Community 45 - "Community 45"
Cohesion: 0.12
Nodes (30): Insertable, StockMovementRow, UpdateCompanion, CategoriesCompanion, CategoryRow, CustomerRow, CustomersCompanion, DataClass (+22 more)

### Community 46 - "Community 46"
Cohesion: 0.11
Nodes (30): AuthRepositoryImpl, AuthRepository, CashierRepositoryImpl, CashierRepository, DebtRepositoryImpl, DebtRepository, SettingsRepository, _MockDebtRepository (+22 more)

### Community 47 - "Community 47"
Cohesion: 0.08
Nodes (27): CloudBackupItem, PrinterDevice, _MockAuthBloc, _MockAuthRepository, _MockBackupBloc, _MockPrinterBloc, _MockSettingsBloc, package:mocktail/mocktail.dart (+19 more)

### Community 48 - "Community 48"
Cohesion: 0.07
Nodes (27): ../../../../core/formatting/formatters.dart, ../../domain/entities/printer_device.dart, GlobalKey, clearInlineFeedback, copyTransactionId, dispose, feedbackNotifier, handlePrinterFeedback (+19 more)

### Community 49 - "Community 49"
Cohesion: 0.07
Nodes (27): DateTime, int?, createdAt, fileName, id, props, sizeBytes, createdAt (+19 more)

### Community 50 - "Community 50"
Cohesion: 0.17
Nodes (29): CartBloc, handleOpenHeldList, removeItemWithUndo, handleReceiptReady, openCustomItemDialog, build, CartLineRow, _ProductGridCard (+21 more)

### Community 51 - "Community 51"
Cohesion: 0.08
Nodes (27): Cubit, activeIcon, AdaptiveShell, _badgeIcon, _branchToPhoneIndex, build, dotColor, _goBranch (+19 more)

### Community 52 - "Community 52"
Cohesion: 0.07
Nodes (26): AppProductAvatar, AppSegmentedPill, borderRadius, build, _hash, _initials, name, onChanged (+18 more)

### Community 53 - "Community 53"
Cohesion: 0.07
Nodes (27): active, barcodeController, barcodeFocusNode, barcodeModeNotifier, createState, dispose, isWholesale, label (+19 more)

### Community 54 - "Community 54"
Cohesion: 0.07
Nodes (26): ../../app/shell/navigation_badge_cubit.dart, ../config/app_flavor.dart, ../database/app_database.dart, ../../features/auth/data/datasources/auth_local_datasource.dart, ../../features/auth/data/datasources/cloud_auth_datasource.dart, ../../features/auth/data/repositories/auth_repository_impl.dart, ../../features/auth/domain/repositories/auth_repository.dart, ../../features/backup/data/datasources/cloud_backup_datasource.dart (+18 more)

### Community 55 - "Community 55"
Cohesion: 0.08
Nodes (26): BonsoirBroadcast?, BonsoirDiscovery?, BonsoirLanDiscoveryService, _broadcast, DiscoveredLanHost, discoverHosts, _discovery, _discoveryController (+18 more)

### Community 56 - "Community 56"
Cohesion: 0.07
Nodes (26): int get, cartItemId, categoryId, change, copyWith, createdAt, customerName, fromJson (+18 more)

### Community 57 - "Community 57"
Cohesion: 0.18
Nodes (27): DebtsBloc, build, _DebtsPageState, build, clearFilters, CustomerListPane, CustomerListPaneMixin, _CustomerListPaneState (+19 more)

### Community 58 - "Community 58"
Cohesion: 0.08
Nodes (26): AddCustomerDialog, _AddCustomerDialogState, _amountController, _amountErrorNotifier, _applyPercentage, build, _copyMessage, createState (+18 more)

### Community 59 - "Community 59"
Cohesion: 0.16
Nodes (27): ProductsBloc, confirmDeleteProduct, _onScroll, openStockAdjustSheet, ProductsPageMixin, resetFilters, selectStockFilter, build (+19 more)

### Community 60 - "Community 60"
Cohesion: 0.08
Nodes (25): ../../domain/repositories/debt_repository.dart, addCustomer, _dateWhereClause, _db, deleteCustomer, getCustomerNameByTransactionId, getCustomersWithDebtSummaryPage, getDebtPaymentsTotalInRange (+17 more)

### Community 61 - "Community 61"
Cohesion: 0.08
Nodes (24): @pragma, _PluginRegistrant, register, package:bonsoir_linux/bonsoir_linux.dart, package:file_picker/file_picker.dart, package:file_selector_linux/file_selector_linux.dart, package:file_selector_macos/file_selector_macos.dart, package:file_selector_windows/file_selector_windows.dart (+16 more)

### Community 62 - "Community 62"
Cohesion: 0.08
Nodes (24): ../constants/app_constants.dart, FocusNode, AppSearchField, _AppSearchFieldState, autofocus, build, controller, createState (+16 more)

### Community 63 - "Community 63"
Cohesion: 0.08
Nodes (24): AppConstants, backupReminderInterval, barcodeDebounceDuration, customProductIdPrefix, defaultPageSize, defaultReceiptFooter, defaultStoreName, googleDriveScopes (+16 more)

### Community 64 - "Community 64"
Cohesion: 0.08
Nodes (24): _onCloudList, _onCloudRestore, _onCloudUpload, _onLocalExport, _onLocalImport, _repository, props, props (+16 more)

### Community 65 - "Community 65"
Cohesion: 0.17
Nodes (25): CatalogBloc, CashierPageMixin, handleScanOutcome, _onGridScroll, submitBarcode, CashierPage, _CashierPageState, build (+17 more)

### Community 66 - "Community 66"
Cohesion: 0.19
Nodes (25): CheckoutBloc, CartPaymentPanelMixin, handleCashCheckout, handleDebtCheckout, handleHoldCart, handleQrisCheckout, handleReset, switchPaymentMethod (+17 more)

### Community 67 - "Community 67"
Cohesion: 0.21
Nodes (25): PrinterBloc, PrinterDiscoverySheet, show, build, PrinterSheet, MockBloc, _MockPrinterBloc, _MockPrinterBloc (+17 more)

### Community 68 - "Community 68"
Cohesion: 0.08
Nodes (23): AppLocalizations get, AppScreenConfig get, AppScreenData get, AppScreenSizeClass get, BuildContext, ../constants/app_breakpoints.dart, double get, BuildContextExtensions (+15 more)

### Community 69 - "Community 69"
Cohesion: 0.10
Nodes (23): ../../../cashier/domain/entities/cart_item.dart, ../../../cashier/presentation/widgets/receipt_dialog.dart, ../../../../core/sharing/pos_share_helper.dart, ../../../history/presentation/widgets/history_ledger_widgets.dart, confirmDeleteCustomer, DebtsPageMixin, handleDebtsFeedback, _isOpeningDetail (+15 more)

### Community 70 - "Community 70"
Cohesion: 0.09
Nodes (23): ../../../../core/widgets/app_search_field.dart, build, categories, category, _CategoryGridTile, categoryId, CategoryPickerResult, CategoryPickerSheet (+15 more)

### Community 71 - "Community 71"
Cohesion: 0.08
Nodes (23): ../../domain/repositories/cashier_repository.dart, createCashCheckout, createDebtCheckout, createQrisCheckout, _dateWhereClause, _db, deleteHeldCart, getBestSellerSummary (+15 more)

### Community 72 - "Community 72"
Cohesion: 0.09
Nodes (21): hasMore, items, PaginatedResult, props, accountId, AuthAccount, AuthProviderType, displayName (+13 more)

### Community 73 - "Community 73"
Cohesion: 0.09
Nodes (23): applyDatePreset, buildGroupedSlots, dispose, entry, exportSalesCsv, handleHistoryFeedback, HistoryDayHeaderSlot, HistoryEntrySlot (+15 more)

### Community 74 - "Community 74"
Cohesion: 0.09
Nodes (22): ../../../../core/widgets/app_product_avatar.dart, ../../../../core/widgets/app_quantity_stepper.dart, availableStock, CartEditQuantityDialog, _CartEditQuantityDialogState, CartQrisFullscreenDialog, CartSmartBillChip, _controller (+14 more)

### Community 75 - "Community 75"
Cohesion: 0.09
Nodes (22): ../../domain/repositories/printer_repository.dart, EasyThermalPrinter, autoConnectSavedPrinter, connect, _connectedDeviceId, _db, disconnect, _ensureConnectedDeviceId (+14 more)

### Community 76 - "Community 76"
Cohesion: 0.09
Nodes (22): _onCashSubmitted, _onDebtSubmitted, _onExactCash, _onNumpadPressed, _onQrisSubmitted, _onReset, _repository, props (+14 more)

### Community 77 - "Community 77"
Cohesion: 0.09
Nodes (21): core/di/service_locator.dart, ../core/responsive/app_screen.dart, ../core/theme/app_theme.dart, ../../features/auth/presentation/bloc/auth_bloc.dart, ../../features/cashier/presentation/bloc/cart_bloc.dart, ../../features/categories/presentation/bloc/categories_bloc.dart, ../../features/lan_sync/domain/entities/lan_sync_models.dart, ../../features/lan_sync/presentation/bloc/lan_sync_bloc.dart (+13 more)

### Community 78 - "Community 78"
Cohesion: 0.10
Nodes (20): ../../../../core/error/result.dart, ../../domain/entities/category.dart, ../entities/category.dart, ../../../lan_sync/data/services/hlc_clock.dart, ../../../lan_sync/domain/entities/lan_sync_models.dart, addCategory, CategoryRepositoryImpl, _db (+12 more)

### Community 79 - "Community 79"
Cohesion: 0.09
Nodes (21): ../../domain/entities/product.dart, ../../domain/entities/stock_movement.dart, ../../domain/repositories/product_repository.dart, addProduct, adjustStock, _categorySyncIdFor, _db, deleteProduct (+13 more)

### Community 80 - "Community 80"
Cohesion: 0.09
Nodes (21): _CheckoutOutcomeStrip, createState, _DashedDivider, feedback, _InlineFeedbackBanner, isConnected, isReprint, item (+13 more)

### Community 81 - "Community 81"
Cohesion: 0.22
Nodes (22): HistoryBloc, handlePullRefresh, HistoryPageMixin, _onScroll, openTransactionDetail, pickDateRange, build, HistoryPage (+14 more)

### Community 82 - "Community 82"
Cohesion: 0.18
Nodes (11): LanSyncForegroundService, MainActivity, FlutterActivity, FlutterEngine, IBinder, Intent, MethodChannel, Notification (+3 more)

### Community 83 - "Community 83"
Cohesion: 0.10
Nodes (20): ../bloc/products_bloc.dart, ../../../categories/domain/entities/category.dart, ../../../categories/presentation/bloc/categories_bloc.dart, compactTabNotifier, dispose, exportInventoryCsv, handleProductsFeedback, initState (+12 more)

### Community 84 - "Community 84"
Cohesion: 0.10
Nodes (20): AppFormatters, capitalize, currency, date, _dateFormat, dateTime, _dateTimeFormat, _idrNumber (+12 more)

### Community 85 - "Community 85"
Cohesion: 0.10
Nodes (20): barcodeController, barcodeFocusNode, barcodeModeNotifier, dispose, gridScrollController, _handleHardwareKey, _hidBuffer, initState (+12 more)

### Community 86 - "Community 86"
Cohesion: 0.12
Nodes (19): ../../../../core/widgets/app_summary_row.dart, actualCashController, build, _buildReportData, CashierClosingSheet, CashierClosingSheetMixin, _CashierClosingSheetState, createState (+11 more)

### Community 87 - "Community 87"
Cohesion: 0.10
Nodes (19): ../../domain/repositories/settings_repository.dart, clearAllData, clearQrisImage, _db, _decodeValue, _existingQrisPath, _getQrisFile, getSettings (+11 more)

### Community 88 - "Community 88"
Cohesion: 0.11
Nodes (18): ../extensions/context_extensions.dart, IconData, AppConfirmDialog, build, confirmLabel, icon, isDestructive, message (+10 more)

### Community 89 - "Community 89"
Cohesion: 0.11
Nodes (17): ../bloc/backup_bloc.dart, ../bloc/lan_sync_bloc.dart, ../../../../core/theme/app_colors.dart, ../../../../core/theme/app_tokens.dart, lan_sync_settings_sheet.dart, BackupProgressDialog, build, _operationTitle (+9 more)

### Community 90 - "Community 90"
Cohesion: 0.11
Nodes (18): ../../../../core/pagination/paginated_result.dart, ../entities/product.dart, ../entities/stock_movement.dart, addProduct, adjustStock, deleteProduct, getAllProducts, getByBarcode (+10 more)

### Community 91 - "Community 91"
Cohesion: 0.11
Nodes (18): ../entities/cart_item.dart, ../../../history/domain/entities/history_entry.dart, createCashCheckout, createDebtCheckout, createQrisCheckout, deleteHeldCart, getBestSellerSummary, getCustomerNamesByTransactionIds (+10 more)

### Community 92 - "Community 92"
Cohesion: 0.11
Nodes (16): class _MockCloudBackupDataSource extends, dart:io, dart:typed_data, ../entities/cloud_backup_item.dart, BackupRepositoryImpl, BackupRepository, exportLocalBackupFile, listCloudBackups (+8 more)

### Community 93 - "Community 93"
Cohesion: 0.11
Nodes (17): ../../domain/repositories/category_repository.dart, _onAdded, _onDeleted, _onSubscriptionRequested, _onUpdated, _repository, props, props (+9 more)

### Community 94 - "Community 94"
Cohesion: 0.11
Nodes (17): ../entities/customer.dart, addCustomer, deleteCustomer, getCustomerNameByTransactionId, getCustomersWithDebtSummaryPage, getDebtPaymentsTotalInRange, getReceivablesOverview, getRemainingDebtInRange (+9 more)

### Community 95 - "Community 95"
Cohesion: 0.27
Nodes (18): CategoriesBloc, CategoriesPageMixin, confirmDeleteCategory, CategoriesPage, _CategoriesPageState, _MockCategoriesBloc, _MockCategoriesBloc, _MockCategoriesBloc (+10 more)

### Community 96 - "Community 96"
Cohesion: 0.12
Nodes (16): ../entities/printer_device.dart, PrinterRepositoryImpl, autoConnectSavedPrinter, connect, disconnect, getPaperWidth, getSavedPrinter, printClosingReport (+8 more)

### Community 97 - "Community 97"
Cohesion: 0.12
Nodes (16): barcode, categoryId, copyWith, effectivePrice, id, isLowStock, isOutOfStock, lowStockThreshold (+8 more)

### Community 98 - "Community 98"
Cohesion: 0.12
Nodes (16): AppSettingsData, autoPrintReceipt, copyWith, fromStorageString, lastBackupTime, props, qrisImagePath, receiptFooter (+8 more)

### Community 99 - "Community 99"
Cohesion: 0.29
Nodes (16): @DataClassName, @TableIndex, Categories, Customers, DebtPayments, Debts, HeldCarts, Products (+8 more)

### Community 100 - "Community 100"
Cohesion: 0.16
Nodes (15): bool get, Failure? get, failures.dart, data, dataOrNull, ErrorResult, failure, failureOrNull (+7 more)

### Community 101 - "Community 101"
Cohesion: 0.12
Nodes (15): AppChevronRow, AppGroupedSection, build, children, dividerIndent, isDestructive, label, leadingIcon (+7 more)

### Community 102 - "Community 102"
Cohesion: 0.12
Nodes (15): AppQuantityStepper, build, canIncrement, compact, icon, iconColor, onDecrement, onIncrement (+7 more)

### Community 103 - "Community 103"
Cohesion: 0.13
Nodes (14): ../../domain/entities/lan_sync_models.dart, Duration, Exception, connectWebSocket, _createClient, LanClientTransport, LanHttpException, message (+6 more)

### Community 104 - "Community 104"
Cohesion: 0.13
Nodes (14): FilledButton, CartItem, _MockCartBloc, _MockCheckoutBloc, _MockDebtRepository, _MockSettingsRepository, package:pos_app_mobile/features/cashier/presentation/widgets/cart_payment_panel.dart, buildHarness (+6 more)

### Community 105 - "Community 105"
Cohesion: 0.30
Nodes (15): BackupBloc, BackupSheet, CloudBackupsSheet, _importLocalBackup, _openCloudBackupsSheet, main, _MockBackupBloc, _MockBackupBloc (+7 more)

### Community 106 - "Community 106"
Cohesion: 0.14
Nodes (13): app_colors.dart, app_tokens.dart, BorderSide, AppTheme, _buildLightTheme, light, _lightTheme, tabularDigits (+5 more)

### Community 107 - "Community 107"
Cohesion: 0.14
Nodes (13): ../../features/debts/domain/repositories/debt_repository.dart, ../../features/products/domain/repositories/product_repository.dart, ../../features/settings/domain/repositories/settings_repository.dart, _backupSub, close, copyWith, _debtSub, lowStockCount (+5 more)

### Community 108 - "Community 108"
Cohesion: 0.15
Nodes (12): action, AppEmptyState, build, icon, message, subtitle, AppToast, show (+4 more)

### Community 109 - "Community 109"
Cohesion: 0.14
Nodes (13): compare, _counter, deviceId, format, HlcClock, _lastMs, newId, receive (+5 more)

### Community 110 - "Community 110"
Cohesion: 0.15
Nodes (12): ../bloc/debts_bloc.dart, ../../../cashier/domain/repositories/cashier_repository.dart, ../../domain/entities/customer.dart, ../../../lan_sync/presentation/widgets/lan_sync_status_widgets.dart, cashierRepository, createState, DebtReminderShareCallback, onShareReminder (+4 more)

### Community 111 - "Community 111"
Cohesion: 0.15
Nodes (12): ../bloc/history_bloc.dart, ../../../../core/export/pos_csv_exporter.dart, cashierRepository, ClosingReportShareCallback, createState, debtRepository, onShareClosingReport, onShareCsv (+4 more)

### Community 112 - "Community 112"
Cohesion: 0.18
Nodes (12): ../../../../core/constants/app_constants.dart, _channel, CloudAuthDataSource, _ensureInitialized, GoogleAuthDataSource, HuaweiAuthDataSource, _initialized, requestDriveAccessToken (+4 more)

### Community 113 - "Community 113"
Cohesion: 0.15
Nodes (12): ../../../../core/error/failures.dart, ../../../../core/network/connectivity_service.dart, ../datasources/auth_local_datasource.dart, ../datasources/cloud_auth_datasource.dart, _cloudDataSource, _connectivityService, continueOfflineLocal, getCachedAccount (+4 more)

### Community 114 - "Community 114"
Cohesion: 0.15
Nodes (12): EdgeInsetsGeometry, AppSurfaceCard, backgroundColor, borderColor, borderRadius, borderWidth, build, child (+4 more)

### Community 115 - "Community 115"
Cohesion: 0.15
Nodes (12): ../entities/app_settings.dart, clearAllData, clearQrisImage, getSettings, saveAutoPrintReceipt, saveLastBackupTime, saveQrisImageFromPath, saveReceiptFooter (+4 more)

### Community 116 - "Community 116"
Cohesion: 0.17
Nodes (11): app/app.dart, dart:async, bootstrap, _configureDevicePostFrame, database, flavorConfig, secureStorage, setupServiceLocator (+3 more)

### Community 117 - "Community 117"
Cohesion: 0.17
Nodes (11): AppBreakpoints, AppScreenSizeClass, classify, compact, expanded, isCompact, isExpanded, isMedium (+3 more)

### Community 118 - "Community 118"
Cohesion: 0.18
Nodes (10): CustomPainter, double?, _ScannerReticlePainter, borderRadius, build, KasiraBrandMark, _KasiraReceiptPainter, paint (+2 more)

### Community 119 - "Community 119"
Cohesion: 0.20
Nodes (10): _channel, LanForegroundBridge, MethodChannelLanForegroundBridge, openBatteryOptimizationSettings, startHostForeground, stopHostForeground, updateHostNotification, package:flutter/services.dart (+2 more)

### Community 120 - "Community 120"
Cohesion: 0.20
Nodes (9): Client, http.BaseClient, AuthenticatedHttpClient, close, _headers, _inner, send, Map (+1 more)

### Community 121 - "Community 121"
Cohesion: 0.20
Nodes (9): Color, AppSummaryRow, build, isEmphasized, label, labelColor, value, valueColor (+1 more)

### Community 122 - "Community 122"
Cohesion: 0.22
Nodes (8): build_end, build_start, code_assets, data_assets, dependencies, file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/.dart_tool/package_config.json, file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/pubspec.yaml, file:///Users/robbysuryapratama/fvm/versions/3.47.9/bin/cache/dart-sdk/version

### Community 123 - "Community 123"
Cohesion: 0.22
Nodes (8): build_end, build_start, code_assets, data_assets, dependencies, file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/.dart_tool/package_config.json, file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/pubspec.yaml, file:///Users/robbysuryapratama/fvm/versions/3.47.9/bin/cache/dart-sdk/version

### Community 124 - "Community 124"
Cohesion: 0.22
Nodes (8): build_end, build_start, code_assets, data_assets, dependencies, file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/.dart_tool/package_config.json, file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/pubspec.yaml, file:///Users/robbysuryapratama/fvm/versions/3.47.9/bin/cache/dart-sdk/version

### Community 125 - "Community 125"
Cohesion: 0.22
Nodes (8): build_end, build_start, code_assets, data_assets, dependencies, file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/.dart_tool/package_config.json, file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/pubspec.yaml, file:///Users/robbysuryapratama/fvm/versions/3.47.9/bin/cache/dart-sdk/version

### Community 126 - "Community 126"
Cohesion: 0.29
Nodes (6): bootstrap.dart, core/config/app_flavor.dart, bootstrap, main, bootstrap, main

### Community 127 - "Community 127"
Cohesion: 0.29
Nodes (7): Connectivity, Future, _connectivity, ConnectivityService, ConnectivityServiceImpl, isOnline, package:connectivity_plus/connectivity_plus.dart

### Community 128 - "Community 128"
Cohesion: 0.25
Nodes (7): build_end, build_start, code_assets, data_assets, dependencies, file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/.dart_tool/package_config.json, file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/pubspec.yaml

### Community 129 - "Community 129"
Cohesion: 0.25
Nodes (7): build_end, build_start, code_assets, data_assets, dependencies, file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/.dart_tool/package_config.json, file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/pubspec.yaml

### Community 130 - "Community 130"
Cohesion: 0.25
Nodes (7): build_end, build_start, code_assets, data_assets, dependencies, file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/.dart_tool/package_config.json, file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/pubspec.yaml

### Community 131 - "Community 131"
Cohesion: 0.25
Nodes (7): build_end, build_start, code_assets, data_assets, dependencies, file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/.dart_tool/package_config.json, file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/pubspec.yaml

### Community 132 - "Community 132"
Cohesion: 0.25
Nodes (7): build_end, build_start, code_assets, data_assets, dependencies, file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/.dart_tool/package_config.json, file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/pubspec.yaml

### Community 133 - "Community 133"
Cohesion: 0.25
Nodes (7): AppSheetHeader, build, leading, subtitle, title, trailing, String?

### Community 134 - "Community 134"
Cohesion: 0.29
Nodes (6): ../entities/auth_account.dart, continueOfflineLocal, getCachedAccount, getCloudDriveAccessToken, signInWithCloudProvider, signOut

### Community 135 - "Community 135"
Cohesion: 0.33
Nodes (5): AppFlavorConfig, CloudProvider, googleServerClientId, huaweiAppId, provider

### Community 136 - "Community 136"
Cohesion: 0.40
Nodes (6): ReceiptDialogMixin, build, ReceiptDialog, _ReceiptDialogState, main, PrinterReceiptPrintRequested

### Community 137 - "Community 137"
Cohesion: 0.40
Nodes (6): AppLocalizations, _AppLocalizationsDelegate, AppLocalizationsEn, AppLocalizationsId, of, LocalizationsDelegate

### Community 138 - "Community 138"
Cohesion: 0.67
Nodes (3): @immutable, AppScreenConfig, AppScreenData

### Community 139 - "Community 139"
Cohesion: 0.67
Nodes (3): _PosMobileAppState, PrinterInitialized, WidgetsBindingObserver

## Knowledge Gaps
- **3695 isolated node(s):** `build_start`, `build_end`, `file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/.dart_tool/package_config.json`, `file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/pubspec.yaml`, `file:///Users/robbysuryapratama/fvm/versions/3.47.9/bin/cache/dart-sdk/version` (+3690 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 3964 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **2 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AppDatabase` connect `Community 15` to `Community 3`, `Community 5`, `Community 71`, `Community 40`, `Community 75`, `Community 78`, `Community 79`, `Community 116`, `Community 20`, `Community 54`, `Community 22`, `Community 87`, `Community 60`?**
  _High betweenness centrality (0.015) - this node is a cross-community bridge._
- **Why does `VoidCallback` connect `Community 114` to `Community 4`, `Community 101`, `Community 38`, `Community 102`, `Community 70`, `Community 74`, `Community 11`, `Community 42`, `Community 14`, `Community 80`, `Community 51`, `Community 52`, `Community 53`, `Community 22`, `Community 27`, `Community 31`?**
  _High betweenness centrality (0.009) - this node is a cross-community bridge._
- **Why does `PrinterBloc` connect `Community 67` to `Community 65`, `Community 36`, `Community 69`, `Community 136`, `Community 73`, `Community 139`, `Community 11`, `Community 77`, `Community 14`, `Community 80`, `Community 81`, `Community 50`, `Community 23`, `Community 85`, `Community 54`, `Community 86`, `Community 27`?**
  _High betweenness centrality (0.005) - this node is a cross-community bridge._
- **What connects `build_start`, `build_end`, `file:///Users/robbysuryapratama/Development/WebProject/pos-app-mobile/.dart_tool/package_config.json` to the rest of the system?**
  _3695 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Community 0` be split into smaller, more focused modules?**
  _Cohesion score 0.004140786749482402 - nodes in this community are weakly interconnected._
- **Should `Community 1` be split into smaller, more focused modules?**
  _Cohesion score 0.004246284501061571 - nodes in this community are weakly interconnected._
- **Should `Community 2` be split into smaller, more focused modules?**
  _Cohesion score 0.00425531914893617 - nodes in this community are weakly interconnected._