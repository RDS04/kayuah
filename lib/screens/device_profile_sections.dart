part of 'device_profile_screen.dart';

extension _DeviceProfileSections on DeviceProfileScreenState {
  /// Placeholder foto aktivitas: gradasi gelap netral, bukan ilustrasi.
  Widget _photoPlaceholder(int seed, {String? label}) {
    const palettes = [
      [Color(0xFF24352B), Color(0xFF10160F)],
      [Color(0xFF2E3B42), Color(0xFF12181C)],
      [Color(0xFF3A332A), Color(0xFF1A1712)],
      [Color(0xFF27333F), Color(0xFF0F141B)],
    ];
    final colors = palettes[seed % palettes.length];
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned(
            left: 8,
            bottom: 8,
            child: Icon(
              Icons.photo_camera_outlined,
              size: 16,
              color: Colors.white54,
            ),
          ),
          if (label != null)
            Center(
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _openGallery() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Foto aktivitas')),
          body: GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 4 / 3,
            ),
            itemCount: 8,
            itemBuilder: (context, index) => ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: _photoPlaceholder(
                index,
                label: 'Foto contoh ${index + 1}',
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openMutualPeople() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final scheme = Theme.of(context).colorScheme;
            return SafeArea(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                children: [
                  const Text(
                    'Pengguna Kayuah Lainnya',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.settings.userId > 0
                        ? 'Ikuti akun lain untuk terhubung di komunitas Kayuah.'
                        : 'Masuk dengan akun untuk mengikuti pengguna lain.',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  if (_otherUsers.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'Belum ada akun lain yang tersedia.',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    )
                  else
                    for (final person in _otherUsers) ...[
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: AppColors.asphalt,
                          foregroundColor: Colors.white,
                          child: Text(
                            person.initials,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        title: Text(
                          person.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(person.subtitle),
                        trailing: OutlinedButton(
                          onPressed: widget.settings.userId <= 0
                              ? null
                              : () async {
                                  final confirmed =
                                      await confirmFollowToggleDialog(
                                    context,
                                    userName: person.name,
                                    currentlyFollowing: person.following,
                                  );
                                  if (!confirmed || !context.mounted) return;
                                  final res =
                                      await const AuthService().toggleFollowUser(
                                    baseUrl: widget.settings.apiBaseUrl,
                                    followerId: widget.settings.userId,
                                    followingId: person.userId,
                                  );
                                  if (res == null || !mounted) return;
                                  final isNowFollowing =
                                      res['isFollowing'] == true;
                                  final newFollowingCount =
                                      (res['followingCount'] as num?)?.toInt();
                                  setSheetState(() {
                                    person.following = isNowFollowing;
                                  });
                                  _updateState(() {
                                    if (newFollowingCount != null) {
                                      _following = newFollowingCount;
                                    }
                                  });
                                  if (sheetContext.mounted) {
                                    ScaffoldMessenger.of(sheetContext)
                                        .showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          isNowFollowing
                                              ? 'Berhasil mengikuti ${person.name}.'
                                              : 'Berhenti mengikuti ${person.name}.',
                                        ),
                                      ),
                                    );
                                  }
                                },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.signOrange,
                            side: const BorderSide(
                              color: AppColors.signOrange,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                          ),
                          child: Text(
                            person.following ? 'Mengikuti' : 'Ikuti',
                          ),
                        ),
                      ),
                      Divider(
                        height: 1,
                        color: scheme.outlineVariant,
                      ),
                    ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _followStat(String label, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.signOrange,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: scheme.onSurface,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _profileHeader() {
    final scheme = Theme.of(context).colorScheme;
    final userName = widget.settings.userName.trim().isNotEmpty
        ? widget.settings.userName.trim()
        : 'Pesepeda Padang';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Strip foto aktivitas + foto profil tumpang tindih.
        SizedBox(
          height: 128,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Row(
                children: [
                  for (var i = 0; i < 4; i++)
                    Expanded(
                      child: InkWell(
                        onTap: _openGallery,
                        child: SizedBox(
                          height: 92,
                          child: _photoPlaceholder(
                            i,
                            label: i == 3 ? 'Semua foto' : null,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Positioned(
                left: 16,
                top: 56,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.signOrange,
                    border: Border.all(color: scheme.surface, width: 3),
                  ),
                  child: const Icon(
                    Icons.person,
                    size: 38,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                userName,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Padang, Sumatera Barat',
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Merekam rute sepeda, lari, dan jalan di Padang dengan '
                'Kayuh — offline-first, tersinkron ke rekap admin.',
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _followStat(
                    'Mengikuti',
                    formatNumber(_following),
                  ),
                  const SizedBox(width: 28),
                  _followStat('Pengikut', formatNumber(_followers)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Divider(height: 1, color: scheme.outlineVariant),
        InkWell(
          onTap: _openMutualPeople,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.asphalt,
                  foregroundColor: Colors.white,
                  child: Text(
                    _otherUsers.isNotEmpty ? _otherUsers.first.initials : 'K',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _otherUsers.isNotEmpty
                        ? 'Temukan akun Kayuah lainnya (${_otherUsers.length})'
                        : 'Temukan akun Kayuah lainnya',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 14,
                    ),
                  ),
                ),
                const Text(
                  'Lihat semua',
                  style: TextStyle(
                    color: AppColors.signOrange,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        Divider(height: 1, color: scheme.outlineVariant),
      ],
    );
  }

  Widget _modeChips() {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final mode in ActivityMode.values) ...[
            InkWell(
              onTap: () => _updateState(() => _profileMode = mode),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: mode == _profileMode
                        ? AppColors.signOrange
                        : scheme.outlineVariant,
                    width: mode == _profileMode ? 1.4 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _modeIcon(mode),
                      size: 18,
                      color: mode == _profileMode
                          ? AppColors.signOrange
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      mode.label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: mode == _profileMode
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: mode == _profileMode
                            ? AppColors.signOrange
                            : scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}
