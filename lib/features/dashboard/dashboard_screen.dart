import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design_tokens.dart';
import '../../l10n/l10n.dart';
import '../../shared/widgets/loading_skeleton.dart';
import 'dashboard_statistics.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(dashboardStatisticsNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.dashboardHeading),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_outlined),
            tooltip: context.l10n.dashboardSearch,
            onPressed: () => context.push('/search'),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: () =>
              ref.read(dashboardStatisticsNotifierProvider.notifier).refresh(),
          child: statsAsync.when(
            loading: () => const DashboardSkeleton(),
            error: (e, _) => CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 48),
                        const SizedBox(height: Spacing.lg),
                        Text(context.l10n.dashboardFailed),
                        const SizedBox(height: Spacing.sm),
                        Text(
                          e.toString(),
                          style: Theme.of(context).textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: Spacing.lg),
                        FilledButton.tonal(
                          onPressed: () =>
                              ref.invalidate(dashboardStatisticsNotifierProvider),
                          child: Text(context.l10n.commonRetry),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            data: (stats) => _DashboardBody(stats: stats),
          ),
        ),
      ),
    );
  }
}

class _DashboardBody extends StatelessWidget {
  final DashboardStatistics stats;

  const _DashboardBody({required this.stats});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(Spacing.lg),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: Spacing.md,
          mainAxisSpacing: Spacing.md,
          childAspectRatio: 1.2,
          children: [
            _StatCard(
              icon: Icons.description_outlined,
              label: context.l10n.dashboardDocuments,
              value: stats.documentsTotal.toString(),
              onTap: (ctx) => ctx.go('/documents'),
            ),
            _StatCard(
              icon: Icons.inbox_outlined,
              label: context.l10n.navInbox,
              value: stats.documentsInbox.toString(),
              onTap: (ctx) => ctx.push('/inbox'),
            ),
            _StatCard(
              icon: Icons.label_outline,
              label: context.l10n.dashboardTags,
              value: stats.tagCount.toString(),
            ),
            _StatCard(
              icon: Icons.person_outline,
              label: context.l10n.dashboardCorrespondents,
              value: stats.correspondentCount.toString(),
            ),
            _StatCard(
              icon: Icons.folder_outlined,
              label: context.l10n.dashboardTypes,
              value: stats.documentTypeCount.toString(),
            ),
            _StatCard(
              icon: Icons.storage_outlined,
              label: context.l10n.dashboardPaths,
              value: stats.storagePathCount.toString(),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final void Function(BuildContext)? onTap;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasAction = onTap != null;

    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Semantics(
        label: '$label: $value',
        button: hasAction,
        child: InkWell(
          onTap: hasAction ? () => onTap!(context) : null,
          borderRadius: BorderRadius.circular(Radii.md),
          child: Padding(
            padding: const EdgeInsets.all(Spacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: colorScheme.primary, size: 20),
                    if (hasAction) ...[
                      const Spacer(),
                      Icon(
                        Icons.chevron_right,
                        color: colorScheme.onSurfaceVariant,
                        size: 16,
                      ),
                    ],
                  ],
                ),
                const Spacer(),
                Text(
                  value,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
