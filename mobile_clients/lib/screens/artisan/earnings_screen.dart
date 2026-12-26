import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../themes/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/stat_card.dart';

class EarningsScreen extends StatelessWidget {
  const EarningsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final artisan = context.watch<AuthProvider>().artisanProfile;
    final bookings = context.watch<BookingProvider>().artisanBookings;
    final completed =
        bookings.where((b) => b.isCompleted && b.finalCost != null).toList()
          ..sort(
            (a, b) => (a.completedAt ?? a.updatedAt).compareTo(
              b.completedAt ?? b.updatedAt,
            ),
          );

    final recent = completed.length > 7
        ? completed.sublist(completed.length - 7)
        : completed;

    return Scaffold(
      appBar: AppBar(title: const Text('Earnings')),
      body: artisan == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                final auth = context.read<AuthProvider>();
                final uid = auth.user?.uid;
                await auth.refreshProfile();
                if (uid != null && context.mounted) {
                  context.read<BookingProvider>().listenArtisanBookings(uid);
                }
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.4,
                      children: [
                        StatCard(
                          label: 'Total Earnings',
                          value: Helpers.formatCurrency(artisan.totalEarnings),
                          icon: Icons.account_balance_wallet_outlined,
                          color: AppColors.success,
                        ),
                        StatCard(
                          label: 'Completed Jobs',
                          value: '${artisan.completedBookings}',
                          icon: Icons.check_circle_outline,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Cash and bank transfers are tracked as final job costs — no online payments.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Recent Earnings',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    if (recent.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(
                            child: Text('Complete jobs to see earnings chart'),
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        height: 220,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                            child: BarChart(
                              BarChartData(
                                alignment: BarChartAlignment.spaceAround,
                                maxY:
                                    recent
                                        .map((b) => b.finalCost!)
                                        .reduce((a, b) => a > b ? a : b) *
                                    1.2,
                                titlesData: FlTitlesData(
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      getTitlesWidget: (value, meta) {
                                        final i = value.toInt();
                                        if (i < 0 || i >= recent.length)
                                          return const SizedBox.shrink();
                                        final date =
                                            recent[i].completedAt ??
                                            recent[i].updatedAt;
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            top: 8,
                                          ),
                                          child: Text(
                                            '${date.day}/${date.month}',
                                            style: const TextStyle(
                                              fontSize: 10,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  leftTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      reservedSize: 40,
                                      getTitlesWidget: (value, meta) => Text(
                                        '₦${(value / 1000).toStringAsFixed(0)}k',
                                        style: const TextStyle(fontSize: 10),
                                      ),
                                    ),
                                  ),
                                  topTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                  rightTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                ),
                                gridData: const FlGridData(show: false),
                                borderData: FlBorderData(show: false),
                                barGroups: List.generate(recent.length, (i) {
                                  return BarChartGroupData(
                                    x: i,
                                    barRods: [
                                      BarChartRodData(
                                        toY: recent[i].finalCost!,
                                        color: AppColors.primary,
                                        width: 16,
                                        borderRadius:
                                            const BorderRadius.vertical(
                                              top: Radius.circular(6),
                                            ),
                                      ),
                                    ],
                                  );
                                }),
                              ),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    if (recent.isNotEmpty)
                      SizedBox(
                        height: 180,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: LineChart(
                              LineChartData(
                                gridData: const FlGridData(show: false),
                                titlesData: const FlTitlesData(show: false),
                                borderData: FlBorderData(show: false),
                                lineBarsData: [
                                  LineChartBarData(
                                    spots: List.generate(
                                      recent.length,
                                      (i) => FlSpot(
                                        i.toDouble(),
                                        recent[i].finalCost!,
                                      ),
                                    ),
                                    isCurved: true,
                                    color: AppColors.secondary,
                                    barWidth: 3,
                                    dotData: const FlDotData(show: true),
                                    belowBarData: BarAreaData(
                                      show: true,
                                      color: AppColors.secondary.withValues(
                                        alpha: 0.15,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    ...completed.reversed
                        .take(10)
                        .map(
                          (b) => ListTile(
                            title: Text(b.clientName),
                            subtitle: Text(
                              Helpers.formatDate(b.completedAt ?? b.updatedAt),
                            ),
                            trailing: Text(
                              Helpers.formatCurrency(b.finalCost!),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
    );
  }
}
