import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/widgets/status_views.dart';

/// Persistent footer action bar on [SubmissionReviewScreen].
class ReviewFooterBar extends StatelessWidget {
  const ReviewFooterBar({
    super.key,
    required this.saving,
    required this.isEditingExisting,
    required this.hasMoreInQueue,
    required this.nextQueueIndex,
    required this.queueTotal,
    required this.onSaveAndFinish,
    required this.onSavePrimary,
  });

  final bool saving;
  final bool isEditingExisting;
  final bool hasMoreInQueue;
  final int nextQueueIndex;
  final int queueTotal;
  final VoidCallback onSaveAndFinish;
  final VoidCallback onSavePrimary;

  @override
  Widget build(BuildContext context) {
    return NyBottomActionBar(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: Row(
        children: [
          Expanded(
            child: OutlineButton(
              onPressed: saving ? null : onSaveAndFinish,
              child: const Text('Save & Finish'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: PrimaryButton(
              onPressed: saving ? null : onSavePrimary,
              leading: saving
                  ? const CircularProgressIndicator(size: 15)
                  : Icon(
                      hasMoreInQueue
                          ? LucideIcons.arrowRight
                          : (isEditingExisting
                                ? LucideIcons.check
                                : LucideIcons.camera),
                      size: 16,
                    ),
              child: Text(
                hasMoreInQueue
                    ? 'Save & Next ($nextQueueIndex/$queueTotal)'
                    : (isEditingExisting ? 'Update Grade' : 'Save & Scan Next'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
