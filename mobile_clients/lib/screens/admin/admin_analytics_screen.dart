import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/admin_provider.dart';
import '../../providers/category_provider.dart';
import '../../routes/app_routes.dart';
import '../../themes/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/admin_drawer.dart';
import '../../widgets/admin_guard.dart';

class AdminAnalyticsScreen extends StatefulWidget {
  const AdminAnalyticsScreen({super.key});

  @override
  State<AdminAnalyticsScreen> createState() => _AdminAnalyticsScreenState();
}

class _AdminAnalyticsScreenState extends State<AdminAnalyticsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProvider>().loadAnalytics();
      context.read<CategoryProvider>().init(seedIfEmpty: false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      child: Builder(
        builder: (context) {
          final admin = context.watch<AdminProvider>();
          final categories = context.watch<CategoryProvider>().categories;
          final byStatus = admin.bookingsByStatus;
          final topCats = admin.topCategories;

          return Scaffold(
            appBar: AppBar(title: const Text('Analytics')),
            drawer: const AdminDrawer(selected: AppRoutes.adminAnalytics),
            body: admin.isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: () => admin.loadAnalytics(),
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Bookings by Status',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 16),
                          if (byStatus.isEmpty)
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Center(child: Text('No data')),
                              ),
                            )
                          else
                            SizedBox(
                              height: 240,
                              child: Card(
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    20,
                                    20,
                                    12,
                                  ),
                                  child: Builder(
                                    builder: (context) {
                                      final entries = byStatus.entries.toList();
                                      final maxVal = entries.isEmpty
                                          ? 5.0
                                          : entries
                                                .map((e) => e.value)
                                                .reduce((a, b) => a > b ? a : b)
                                                .toDouble();
                                      final maxY = maxVal == 0
                                          ? 5.0
                                          : (maxVal * 1.25).ceilToDouble();

                                      final spots = List.generate(
                                        entries.length,
                                        (i) {
                                          return FlSpot(
                                            i.toDouble(),
                                            entries[i].value.toDouble(),
                                          );
                                        },
                                      );

                                      return LineChart(
                                        LineChartData(
                                          minX: 0,
                                          maxX: (entries.length - 1).toDouble(),
                                          minY: 0,
                                          maxY: maxY,
                                          gridData: FlGridData(
                                            show: true,
                                            drawVerticalLine: false,
                                            getDrawingHorizontalLine: (value) {
                                              return FlLine(
                                                color: AppColors.primary
                                                    .withValues(alpha: 0.12),
                                                strokeWidth: 1,
                                                dashArray: [4, 4],
                                              );
                                            },
                                          ),
                                          borderData: FlBorderData(show: false),
                                          titlesData: FlTitlesData(
                                            bottomTitles: AxisTitles(
                                              sideTitles: SideTitles(
                                                showTitles: true,
                                                reservedSize: 36,
                                                interval: 1,
                                                getTitlesWidget: (value, meta) {
                                                  final i = value.toInt();
                                                  if (i < 0 ||
                                                      i >= entries.length)
                                                    return const SizedBox.shrink();
                                                  final rawKey = entries[i].key;
                                                  final shortName =
                                                      switch (rawKey) {
                                                        'in_progress' =>
                                                          'In Prog',
                                                        'rescheduled' =>
                                                          'Resched',
                                                        'completed' =>
                                                          'Completed',
                                                        'cancelled' =>
                                                          'Cancelled',
                                                        'pending' => 'Pending',
                                                        'accepted' =>
                                                          'Accepted',
                                                        'rejected' =>
                                                          'Rejected',
                                                        _ => rawKey.replaceAll(
                                                          '_',
                                                          ' ',
                                                        ),
                                                      };
                                                  return SideTitleWidget(
                                                    meta: meta,
                                                    child: Text(
                                                      shortName,
                                                      style: const TextStyle(
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color:
                                                            AppColors.primary,
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                            ),
                                            leftTitles: AxisTitles(
                                              sideTitles: SideTitles(
                                                showTitles: true,
                                                reservedSize: 32,
                                                interval: maxY > 10
                                                    ? (maxY / 4).ceilToDouble()
                                                    : 1,
                                                getTitlesWidget: (value, meta) {
                                                  if (value % 1 != 0)
                                                    return const SizedBox.shrink();
                                                  return Text(
                                                    value.toInt().toString(),
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color:
                                                          Colors.grey.shade600,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  );
                                                },
                                              ),
                                            ),
                                            topTitles: const AxisTitles(
                                              sideTitles: SideTitles(
                                                showTitles: false,
                                              ),
                                            ),
                                            rightTitles: const AxisTitles(
                                              sideTitles: SideTitles(
                                                showTitles: false,
                                              ),
                                            ),
                                          ),
                                          lineTouchData: LineTouchData(
                                            touchTooltipData: LineTouchTooltipData(
                                              getTooltipItems: (touchedSpots) {
                                                return touchedSpots.map((spot) {
                                                  final i = spot.x.toInt();
                                                  final name =
                                                      (i >= 0 &&
                                                          i < entries.length)
                                                      ? entries[i].key
                                                            .replaceAll(
                                                              '_',
                                                              ' ',
                                                            )
                                                      : '';
                                                  return LineTooltipItem(
                                                    '${name.toUpperCase()}\n${spot.y.toInt()} Bookings',
                                                    const TextStyle(
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 12,
                                                    ),
                                                  );
                                                }).toList();
                                              },
                                            ),
                                          ),
                                          lineBarsData: [
                                            LineChartBarData(
                                              spots: spots,
                                              isCurved: true,
                                              curveSmoothness: 0.35,
                                              color: AppColors.primary,
                                              barWidth: 3.5,
                                              isStrokeCapRound: true,
                                              dotData: FlDotData(
                                                show: true,
                                                getDotPainter:
                                                    (
                                                      spot,
                                                      percent,
                                                      barData,
                                                      index,
                                                    ) {
                                                      return FlDotCirclePainter(
                                                        radius: 5,
                                                        color: Colors.white,
                                                        strokeWidth: 3,
                                                        strokeColor:
                                                            AppColors.primary,
                                                      );
                                                    },
                                              ),
                                              belowBarData: BarAreaData(
                                                show: true,
                                                gradient: LinearGradient(
                                                  colors: [
                                                    AppColors.primary
                                                        .withValues(alpha: 0.3),
                                                    AppColors.primary
                                                        .withValues(alpha: 0.0),
                                                  ],
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(height: 24),
                          Text(
                            'Top Categories',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          if (topCats.isEmpty)
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Center(child: Text('No booking data')),
                              ),
                            )
                          else
                            ...topCats.entries.map((e) {
                              final name =
                                  categories
                                      .where((c) => c.id == e.key)
                                      .map((c) => c.name)
                                      .firstOrNull ??
                                  e.key;
                              return Card(
                                child: ListTile(
                                  leading: Icon(
                                    Helpers.categoryIcon(
                                      categories
                                              .where((c) => c.id == e.key)
                                              .map((c) => c.icon)
                                              .firstOrNull ??
                                          'handyman',
                                    ),
                                  ),
                                  title: Text(name),
                                  trailing: Chip(
                                    label: Text('${e.value} bookings'),
                                  ),
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                  ),
          );
        },
      ),
    );
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull {
    final iterator = this.iterator;
    if (iterator.moveNext()) return iterator.current;
    return null;
  }
}
