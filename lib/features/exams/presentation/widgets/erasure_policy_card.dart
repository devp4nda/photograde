import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../core/widgets/status_views.dart';
import '../exam_form_validator.dart';

/// Erasure and cross-out policy selector card inside [ExamFormScreen].
class ErasurePolicyCard extends StatelessWidget {
  const ErasurePolicyCard({
    super.key,
    required this.policy,
    required this.erasureLimitCtrl,
    required this.onPolicyChanged,
    this.erasureError,
    this.onClearErasureError,
  });

  final ErasurePolicyMode policy;
  final TextEditingController erasureLimitCtrl;
  final ValueChanged<ErasurePolicyMode> onPolicyChanged;
  final String? erasureError;
  final VoidCallback? onClearErasureError;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return NyCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const NySectionHeader(label: 'Erasure & Cross-Out Rule'),
          const SizedBox(height: 4),
          Text(
            'Choose whether crossed-out or double-marked items are always invalidated or allowed up to a limit.',
            style: TextStyle(fontSize: 12, color: cs.mutedForeground),
          ),
          const SizedBox(height: 10),
          NySelectableTile(
            selected: policy == ErasurePolicyMode.strict,
            title: 'No Erasures Allowed (0)',
            subtitle: 'Any erased or crossed-out item automatically scores 0',
            onTap: () => onPolicyChanged(ErasurePolicyMode.strict),
          ),
          const SizedBox(height: 8),
          NySelectableTile(
            selected: policy == ErasurePolicyMode.limited,
            title: 'Allow Specific Number of Erasures',
            subtitle:
                'Accept erasures up to the limit; extra ones are invalidated',
            onTap: () => onPolicyChanged(ErasurePolicyMode.limited),
          ),
          const SizedBox(height: 8),
          NySelectableTile(
            selected: policy == ErasurePolicyMode.unlimited,
            title: 'Allow All Erasures (Unlimited)',
            subtitle:
                'Still flags erasures for your review without auto-invalidating',
            onTap: () => onPolicyChanged(ErasurePolicyMode.unlimited),
          ),
          if (policy == ErasurePolicyMode.limited) ...[
            const SizedBox(height: 12),
            NyFormField(
              label: 'Max Allowed Erasures per Paper *',
              controller: erasureLimitCtrl,
              keyboardType: TextInputType.number,
              placeholder: 'e.g. 2 or 3',
              errorText: erasureError,
              onChanged: (_) => onClearErasureError?.call(),
            ),
          ],
        ],
      ),
    );
  }
}
