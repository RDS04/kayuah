part of 'target_weight_sheet.dart';

extension _TargetWeightContent on _TargetWeightSheetState {
  Widget _buildSheetBody(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final aggressive = _dailyCalories > 1000;
    final veryAggressive = _dailyCalories > 2000;
    final weeks = _weeksToTarget;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.94,
      ),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: scheme.outlineVariant,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
            child: Row(
              children: [
                const KayuhLogo(size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Target & Berat Badan',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        'Atur cincin harian dan proyeksi targetmu',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
              children: [
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF141916),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'PROYEKSI RENCANA',
                              style: TextStyle(
                                color: Colors.white60,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${formatDecimal(_currentWeight, digits: 1)} kg → ${formatDecimal(_targetWeight, digits: 1)} kg',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              weeks == null
                                  ? 'Target berat tercapai atau seimbang'
                                  : 'Estimasi ±${weeks.ceil()} minggu · ${formatDecimal(_kgPerWeek, digits: 2)} kg/minggu',
                              style: const TextStyle(
                                color: AppColors.signOrangeSoft,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.signOrange.withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.monitor_weight_outlined,
                          color: AppColors.signOrangeSoft,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                ),
                  _sectionCard(
                    section: TargetSection.kalori,
                    title: 'Target kalori terbakar',
                    icon: Icons.local_fire_department,
                    color: AppColors.signOrange,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(value: false, label: Text('Per hari')),
                            ButtonSegment(value: true, label: Text('Per minggu')),
                          ],
                          selected: {_weekly},
                          onSelectionChanged: (value) {
                            _updateState(() => _weekly = value.first);
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _calorieController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9.,]'),
                            ),
                          ],
                          decoration: InputDecoration(
                            labelText: _weekly
                                ? 'Target kkal per minggu'
                                : 'Target kkal per hari',
                            suffixText: 'kkal',
                            prefixIcon: const Icon(
                              Icons.local_fire_department_outlined,
                            ),
                          ),
                          onChanged: (_) => _updateState(() {}),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Setara ${formatNumber(_dailyCalories)} kkal/hari · '
                          '${formatNumber(_weeklyCalories)} kkal/minggu. '
                          'Rentang aktif realistis biasanya 400–800 kkal/hari.',
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 12.5,
                          ),
                        ),
                        if (aggressive) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.signOrange.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.signOrange.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(
                                      Icons.warning_amber_rounded,
                                      color: AppColors.signOrange,
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Target ini terlalu agresif',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  veryAggressive
                                      ? 'Membakar ${formatNumber(_dailyCalories)} kkal setiap hari tidak realistis dan bisa membuatmu cepat menyerah. Bila maksudmu ${formatNumber(_calorieValue)} kkal per minggu, ubah periodenya.'
                                      : 'Target di atas 1.000 kkal/hari berat dipertahankan. Turunkan bertahap agar cincin tetap bisa tertutup.',
                                ),
                                if (!_weekly && _calorieValue > 2000)
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: TextButton.icon(
                                      onPressed: _convertToWeekly,
                                      icon: const Icon(Icons.swap_horiz),
                                      label: Text(
                                        'Ubah jadi ${formatNumber(_calorieValue)} kkal/minggu',
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _sectionCard(
                    section: TargetSection.langkah,
                    title: 'Target langkah',
                    icon: Icons.directions_walk,
                    color: AppColors.leaf,
                    child: TextField(
                      controller: _stepsController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Langkah per hari',
                        suffixText: 'langkah',
                        prefixIcon: Icon(Icons.directions_walk),
                      ),
                      onChanged: (_) => _updateState(() {}),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _sectionCard(
                    section: TargetSection.waktu,
                    title: 'Target waktu aktif',
                    icon: Icons.schedule,
                    color: AppColors.river,
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _hoursController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Jam',
                              suffixText: 'jam',
                            ),
                            onChanged: (_) => _updateState(() {}),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _minutesController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Menit',
                              suffixText: 'mnt',
                            ),
                            onChanged: (_) => _updateState(() {}),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _sectionCard(
                    section: TargetSection.berat,
                    title: 'Berat badan',
                    icon: Icons.monitor_weight_outlined,
                    color: AppColors.forest,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _currentWeightController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'[0-9.,]'),
                                  ),
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Berat sekarang',
                                  suffixText: 'kg',
                                ),
                                onChanged: (_) => _updateState(() {}),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _targetWeightController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'[0-9.,]'),
                                  ),
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Berat target',
                                  suffixText: 'kg',
                                ),
                                onChanged: (_) => _updateState(() {}),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _applyExample,
                            icon: const Icon(Icons.lightbulb_outline),
                            label: const Text(
                              'Contoh: 120 kg Â· 7.000 kkal/minggu',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  KayuhCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionTitle(
                          title: 'Perkiraan turun berat',
                          subtitle:
                              'Patokan 1 kg lemak â‰ˆ 7.700 kkal defisit. Ini perkiraan, bukan janji medis.',
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _projectionBox(
                                'Per minggu',
                                '${formatDecimal(_kgPerWeek, digits: 2)} kg',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _projectionBox(
                                'Per bulan',
                                '${formatDecimal(_kgPerMonth, digits: 1)} kg',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _projectionBox(
                                'Target tercapai',
                                weeks == null
                                    ? '-'
                                    : 'Â±${weeks.ceil()} minggu',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (_weightToLose > 0)
                          Text(
                            'Dari ${formatDecimal(_currentWeight)} kg ke '
                            '${formatDecimal(_targetWeight)} kg berarti turun '
                            '${formatDecimal(_weightToLose)} kg. Bila target bakar tercapai terus dan makan berada di kebutuhan pemeliharaan, perkiraannya '
                            '${weeks == null ? '-' : 'Â±${formatDecimal(weeks, digits: 1)} minggu'}.',
                          )
                        else
                          const Text(
                            'Berat targetmu sama atau lebih tinggi dari berat sekarang, jadi belum ada perkiraan penurunan.',
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  KayuhCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionTitle(
                          title: 'Cara jalaninnya',
                          subtitle:
                              'Pilih gerak yang paling sanggup kamu ulang setiap minggu.',
                        ),
                        const SizedBox(height: 12),
                        _guidanceRow(
                          ActivityMode.sepeda,
                          'Sepeda',
                          '${_minutesForMode(ActivityMode.sepeda)} menit/hari',
                        ),
                        _guidanceRow(
                          ActivityMode.jalan,
                          'Jalan cepat',
                          '${_minutesForMode(ActivityMode.jalan)} menit/hari',
                        ),
                        _guidanceRow(
                          ActivityMode.lari,
                          'Lari',
                          '${_minutesForMode(ActivityMode.lari)} menit/hari',
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Boleh dibagi: misalnya target mingguan dibagi 5 hari aktif, '
                          'sekitar ${formatNumber(_weeklyCalories / 5)} kkal per sesi, lalu 2 hari lebih ringan. '
                          'Jaga makan sedikit di bawah kebutuhan, cukup protein dan tidur. '
                          'Timbang 3â€“4 kali seminggu pada jam yang sama, lalu lihat rata-rata mingguanâ€”bukan angka satu hari.',
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    MaterialBanner(
                      content: Text(_error!),
                      actions: [
                        TextButton(
                          onPressed: () => _updateState(() => _error = null),
                          child: const Text('Tutup'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check),
                  label: const Text('Simpan target'),
                ),
              ),
            ),
          ],
        ),
      );
  }
}
