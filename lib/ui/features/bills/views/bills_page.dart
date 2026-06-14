import 'package:calendar_view/calendar_view.dart';
import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';
import '../../../../data/models/bill_model.dart';
import '../../../../data/repositories/bill_repository.dart';
import '../../../core/theme/app_colors.dart';
import 'add_bill_page.dart';
import 'bills_list_page.dart';

class BillsPage extends StatefulWidget {
  const BillsPage({super.key});

  @override
  State<BillsPage> createState() => _BillsPageState();
}

class _BillsPageState extends State<BillsPage> {
  final EventController _eventController = EventController();
  final BillRepository _billRepository = BillRepository();
  bool _isCalendarMode = false;
  List<BillModel> _bills = [];
  String _filter = 'bulan_ini';
  int _refreshKey = 0;

  final _filters = {
    'semua': 'Semua',
    'minggu_ini': 'Minggu Ini',
    'bulan_ini': 'Bulan Ini',
    'tahun_ini': 'Tahun Ini',
  };
  static const _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  @override
  void initState() {
    super.initState();
    _loadBillsForCalendar();
  }

  Future<void> _loadBillsForCalendar() async {
    // Fetch all pages for calendar
    List<BillModel> allBills = [];
    int page = 1;
    int lastPage = 1;

    do {
      final response = await _billRepository.getBills(
        page: page,
        periode: _filter,
      );
      allBills.addAll(response.bills);
      lastPage = response.lastPage;
      page++;
    } while (page <= lastPage);

    if (mounted) {
      _bills = allBills;
      // Use addPostFrameCallback to ensure controller is attached
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _populateCalendarEvents();
          setState(() {});
        }
      });
    }
  }

  void _populateCalendarEvents() {
    // Clear all events
    final existing = _eventController.allEvents.toList();
    if (existing.isNotEmpty) {
      _eventController.removeAll(existing);
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    for (final bill in _bills) {
      // Skip lunas bills
      if (bill.status == 'lunas') continue;

      // Show all tagihan (belum_dibayar/terlambat with overdue check)
      final jatuhTempo = bill.jatuhTempo;
      final day = jatuhTempo.day;
      final jatuhTempoDate = DateTime(jatuhTempo.year, jatuhTempo.month, day);
      final isOverdue = bill.isBelumDibayar && jatuhTempoDate.isBefore(today);

      if (bill.isSekali) {
        // Always show on jatuh_tempo date
        _eventController.add(
          CalendarEventData(
            title: '${isOverdue ? "! " : ""}${bill.nama}',
            date: jatuhTempoDate,
            event: 'Rp${_formatNum(bill.nominal.toInt())}',
            color: isOverdue ? const Color(0xFFE53935) : bill.color,
          ),
        );
      } else if (bill.isBulanan) {
        // Start from jatuh_tempo day in the earliest relevant month
        // Go back up to 12 months from now to catch past overdue ones
        final startDate = DateTime(now.year, now.month - 12, day);
        DateTime current = startDate;
        final end = jatuhTempoDate;

        while (current.isBefore(end) || current.isAtSameMomentAs(end)) {
          // Only add if it's after bill creation
          final created = bill.createdAt;
          if (created == null ||
              !current.isBefore(DateTime(created.year, created.month, 1))) {
            final isOverdue = current.isBefore(today);
            _eventController.add(
              CalendarEventData(
                title: '${isOverdue ? "! " : ""}${bill.nama}',
                date: current,
                event: 'Rp${_formatNum(bill.nominal.toInt())}',
                color: isOverdue ? const Color(0xFFE53935) : bill.color,
              ),
            );
          }
          current = DateTime(current.year, current.month + 1, day);
        }
      } else if (bill.isTahunan) {
        // Go back a few years to catch overdue
        final startYear = now.year - 3;
        DateTime current = DateTime(startYear, jatuhTempo.month, day);
        final end = jatuhTempoDate;

        while (current.isBefore(end) || current.isAtSameMomentAs(end)) {
          final created = bill.createdAt;
          if (created == null ||
              !current.isBefore(DateTime(created.year, created.month, 1))) {
            final isOverdue = current.isBefore(today);
            _eventController.add(
              CalendarEventData(
                title: '${isOverdue ? "! " : ""}${bill.nama}',
                date: current,
                event: 'Rp${_formatNum(bill.nominal.toInt())}',
                color: isOverdue ? const Color(0xFFE53935) : bill.color,
              ),
            );
          }
          current = DateTime(current.year + 1, jatuhTempo.month, day);
        }
      }
    }
  }

  String _formatNum(int number) {
    final str = number.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return buffer.toString();
  }

  @override
  void dispose() {
    _eventController.dispose();
    super.dispose();
  }

  void _onDateTap(List<CalendarEventData<Object?>> events, DateTime date) {
    _showAddBillSheet(date);
  }

  void _onEventTap(CalendarEventData<Object?> event, DateTime date) {
    final isOverdue = event.title.startsWith('! ');
    final cleanTitle = isOverdue ? event.title.substring(2) : event.title;

    // Find matching bill
    BillModel? matchingBill;
    for (final b in _bills) {
      if (b.nama == cleanTitle) {
        matchingBill = b;
        break;
      }
    }

    String pengulanganLabel = 'Sekali Bayar';
    String jatuhTempoStr = '';
    if (matchingBill != null) {
      switch (matchingBill.pengulangan) {
        case 'bulanan':
          pengulanganLabel = 'Bulanan';
          break;
        case 'tahunan':
          pengulanganLabel = 'Tahunan';
          break;
        default:
          pengulanganLabel = 'Sekali Bayar';
      }
      final jt = matchingBill.jatuhTempo;
      jatuhTempoStr = '${jt.day} ${_months[jt.month - 1]} ${jt.year}';
    }

    final showLunasButton =
        (matchingBill != null && matchingBill.isBelumDibayar) || isOverdue;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: event.color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child:
                            matchingBill != null &&
                                matchingBill.emoji.isNotEmpty
                            ? Text(
                                matchingBill.emoji,
                                style: const TextStyle(fontSize: 20),
                              )
                            : Icon(
                                Icons.receipt_long_outlined,
                                color: event.color,
                                size: 22,
                              ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cleanTitle,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${date.day} ${_months[date.month - 1]} ${date.year}',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      event.event?.toString() ?? '',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Info chips
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildIconChip(Icons.repeat_rounded, pengulanganLabel),
                    if (isOverdue)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE53935).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              size: 13,
                              color: const Color(0xFFE53935),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Telat',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFFE53935),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (jatuhTempoStr.isNotEmpty)
                      _buildIconChip(
                        Icons.calendar_today_outlined,
                        jatuhTempoStr,
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                // Tandai Lunas button
                if (showLunasButton)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        if (matchingBill != null) {
                          _markBillAsLunas(matchingBill);
                        }
                      },
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('Tandai Lunas'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterChip() {
    return GestureDetector(
      onTap: () {
        showModalBottomSheet(
          context: context,
          backgroundColor: AppColors.surfaceContainerLowest,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          builder: (ctx) {
            return SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ..._filters.entries.map(
                    (e) => ListTile(
                      title: Text(e.value),
                      trailing: _filter == e.key
                          ? Icon(Icons.check_rounded, color: AppColors.primary)
                          : null,
                      onTap: () {
                        Navigator.pop(ctx);
                        setState(() {
                          _filter = e.key;
                          _refreshKey++; // Menaikkan key otomatis memicu reload API di child page
                        });
                        _loadBillsForCalendar();
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _filters[_filter] ?? 'Bulan Ini',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.expand_more_rounded,
              size: 16,
              color: AppColors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIconChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.onSurfaceVariant),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  void _markBillAsLunas(BillModel bill) async {
    final success = await _billRepository.markAsLunas(bill);
    if (mounted) {
      if (success) {
        toastification.show(
          context: context,
          type: ToastificationType.success,
          style: ToastificationStyle.flat,
          title: const Text('Berhasil'),
          description: Text('"${bill.nama}" ditandai lunas'),
          alignment: Alignment.topCenter,
          autoCloseDuration: const Duration(seconds: 3),
          borderRadius: BorderRadius.circular(12.0),
          closeButton: const ToastCloseButton(
            showType: CloseButtonShowType.none,
          ),
          dragToClose: true,
        );
        _loadBillsForCalendar();
      } else {
        toastification.show(
          context: context,
          type: ToastificationType.error,
          style: ToastificationStyle.flat,
          title: const Text('Gagal'),
          description: const Text('Gagal menandai lunas'),
          alignment: Alignment.topCenter,
          autoCloseDuration: const Duration(seconds: 3),
          borderRadius: BorderRadius.circular(12.0),
          closeButton: const ToastCloseButton(
            showType: CloseButtonShowType.none,
          ),
          dragToClose: true,
        );
      }
    }
  }

  void _showAddBillSheet(DateTime date) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return AddBillSheet(
          selectedDate: date,
          onSuccess: () {
            _loadBillsForCalendar();
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return CalendarControllerProvider(
      controller: _eventController,
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment:
                  CrossAxisAlignment.center, // Ubah ke center agar sejajar
              children: [
                // Sisi Kiri: Judul Halaman
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tagihan',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Kelola tagihan bulananmu',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),

                // Sisi Kanan: Filter Chip & Toggle Mode Berdampingan
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildFilterChip(),
                    const SizedBox(width: 8), // Jarak antar tombol di kanan
                    // Toggle calendar/list
                    GestureDetector(
                      onTap: () {
                        setState(() => _isCalendarMode = !_isCalendarMode);
                        if (_isCalendarMode) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) _populateCalendarEvents();
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _isCalendarMode
                                  ? Icons.view_list_rounded
                                  : Icons.calendar_month_rounded,
                              size: 16,
                              color: AppColors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _isCalendarMode ? 'List' : 'Kalender',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Content
          Expanded(
            child: _isCalendarMode
                ? _buildCalendarView()
                : BillsListPage(
                    // Gunakan ValueKey + string filter agar BillsListPage otomatis rebuild & refetch saat filter diganti
                    key: ValueKey('bills_list_${_filter}_$_refreshKey'),
                    periode: _filter,
                    onAddBill: () => _showAddBillSheet(DateTime.now()),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarView() {
    return CalendarThemeProvider(
      calendarTheme: CalendarThemeData(
        monthViewTheme: MonthViewThemeData(
          cellInMonthColor: AppColors.surfaceContainerLowest,
          cellNotInMonthColor: AppColors.secondary.withValues(alpha: 0.05),
          cellTextColor: AppColors.onSurface,
          cellBorderColor: AppColors.secondary.withValues(alpha: 0.15),
          weekDayTileColor: AppColors.secondary.withValues(alpha: 0.08),
          weekDayTextColor: AppColors.onSurface,
          weekDayBorderColor: AppColors.secondary.withValues(alpha: 0.15),
          headerIconColor: AppColors.onSurfaceVariant,
          headerTextColor: AppColors.onSurface,
          headerBackgroundColor: Colors.transparent,
          cellHighlightColor: AppColors.secondary,
        ),
        dayViewTheme: DayViewThemeData.light(),
        weekViewTheme: WeekViewThemeData.light(),
        multiDayViewTheme: MultiDayViewThemeData.light(),
      ),
      child: MonthView(
        controller: _eventController,
        monthViewBuilders: MonthViewBuilders(
          onCellTap: _onDateTap,
          onEventTap: _onEventTap,
          headerStringBuilder: (date, {secondaryDate}) {
            return '${_months[date.month - 1]} ${date.year}';
          },
          cellBuilder: (date, events, isToday, isInMonth, hideDaysNotInMonth) {
            if (hideDaysNotInMonth && !isInMonth) {
              return const SizedBox.shrink();
            }
            return Container(
              padding: const EdgeInsets.all(2),
              child: Column(
                children: [
                  const SizedBox(height: 2),
                  CircleAvatar(
                    radius: 11,
                    backgroundColor: isToday
                        ? AppColors.secondary
                        : Colors.transparent,
                    child: Text(
                      '${date.day}',
                      style: TextStyle(
                        fontSize: 12,
                        color: isToday
                            ? AppColors.onSurface
                            : isInMonth
                            ? AppColors.onSurface
                            : AppColors.onSurfaceVariant.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                  if (events.isNotEmpty)
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.only(top: 2),
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: events.length,
                        itemBuilder: (context, index) {
                          final e = events[index];
                          return GestureDetector(
                            onTap: () => _onEventTap(e, date),
                            child: Container(
                              margin: const EdgeInsets.symmetric(
                                vertical: 1,
                                horizontal: 1,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: e.color,
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Text(
                                e.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: e.color.computeLuminance() > 0.5
                                      ? Colors.black87
                                      : Colors.white,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
          weekDayBuilder: (day) {
            const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
            return Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.08),
              ),
              child: Text(
                days[day],
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
            );
          },
        ),
        monthViewStyle: MonthViewStyle(
          minMonth: DateTime(2020),
          maxMonth: DateTime(2030),
          borderColor: AppColors.secondary.withValues(alpha: 0.15),
          showWeekTileBorder: false,
        ),
        monthViewThemeSettings: MonthViewThemeSettings(
          headerStyle: HeaderStyle(
            decoration: const BoxDecoration(color: Colors.transparent),
            headerTextStyle: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
            ),
            leftIconConfig: IconDataConfig(color: AppColors.onSurfaceVariant),
            rightIconConfig: IconDataConfig(color: AppColors.onSurfaceVariant),
          ),
          weekDayTextStyle: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurface,
          ),
          weekDayBackgroundColor: const Color(0xFFFFF8E1),
          cellsInMonthHighlightColor: AppColors.secondary,
          cellsInMonthHighlightedTitleColor: AppColors.onSurface,
          cellsInMonthTileColor: AppColors.secondary.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}
