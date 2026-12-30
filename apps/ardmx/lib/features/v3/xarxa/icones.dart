import 'package:flutter/material.dart';

import '../dades/cataleg.dart';

IconData iconaAparell(ModelAparell? m) => m == null
    ? Icons.device_unknown_outlined
    : m.perSortides
    ? Icons.developer_board_outlined
    : Icons.highlight_outlined;
