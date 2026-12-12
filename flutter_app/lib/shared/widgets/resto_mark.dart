import 'package:flutter/material.dart';
import '../../core/config.dart';

class RestoMark extends StatelessWidget {
  const RestoMark({super.key, required this.size, this.organizationLogo});

  final double size;
  final String? organizationLogo;

  @override
  Widget build(BuildContext context) {
    final fallback = Image.asset(
      'assets/icon/resto_mark.png',
      fit: BoxFit.contain,
    );
    return SizedBox.square(
      dimension: size,
      child: organizationLogo == null
          ? fallback
          : Image.network(
              '${AppConfig.baseUrl}$organizationLogo',
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}
