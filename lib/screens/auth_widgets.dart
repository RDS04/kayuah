part of 'auth_screen.dart';

extension _AuthWidgets on _KayuahAuthState {
  Widget _socialAndFooter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
                          children: [
                            Expanded(
                              child: Divider(color: Color(0xFFE3DCD4)),
                            ),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                'ATAU',
                                style: TextStyle(
                                  color: Color(0xFF7B8078),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Divider(color: Color(0xFFE3DCD4)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: widget.loading ? null : widget.onGoogle,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: const BorderSide(
                              color: Color(0xFFDDD6CE),
                              width: 1.2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 20,
                                height: 20,
                                child: CustomPaint(painter: _GoogleGLogoPainter()),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                _isLogin
                                    ? 'Masuk dengan Google'
                                    : 'Daftar dengan Google',
                                style: const TextStyle(
                                  color: _black,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_isLogin) ...[
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'Belum mau daftar? ',
                                style: TextStyle(
                                  color: Color(0xFF6B7069),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              GestureDetector(
                                onTap: widget.loading ? null : widget.onGuest,
                                child: const Text(
                                  'Lanjut sebagai tamu',
                                  style: TextStyle(
                                    color: _black,
                                    fontWeight: FontWeight.w800,
                                    decoration: TextDecoration.underline,
                                    decorationColor: _orange,
                                    decorationThickness: 2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _isLogin
                                  ? 'Belum punya akun? '
                                  : 'Sudah punya akun? ',
                              style: const TextStyle(
                                color: Color(0xFF6B7069),
                                fontSize: 13.5,
                              ),
                            ),
                            GestureDetector(
                              onTap: widget.loading
                                  ? null
                                  : () => _updateState(() => _isLogin = !_isLogin),
                              child: Text(
                                _isLogin ? 'Daftar di sini' : 'Masuk di sini',
                                style: const TextStyle(
                                  color: _orange,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
  }

  Widget _header() {
    return Column(
      children: [
        const KayuhLogo(size: 52),
        const SizedBox(height: 10),
        RichText(
          text: const TextSpan(
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
              color: _black,
            ),
            children: [
              TextSpan(text: 'KA'),
              TextSpan(text: 'Y', style: TextStyle(color: _orange)),
              TextSpan(text: 'UA'),
              TextSpan(text: 'H', style: TextStyle(color: _orange)),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: _isLogin
                ? const Column(
                    key: ValueKey('header_login'),
                    children: [
                      SizedBox(height: 4),
                      Text(
                        'Rekam rute, jalan tanpa internet.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF6B7069),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 12),
                      SizedBox(
                        width: 210,
                        height: 22,
                        child: CustomPaint(painter: _RouteArcPainter()),
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }

  Widget _tabs() {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF6ECE6),
        borderRadius: BorderRadius.circular(999),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final pillWidth = constraints.maxWidth / 2;
          return Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                alignment:
                    _isLogin ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  width: pillWidth,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: _orange,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.45),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _orange.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  _tab('Masuk', _isLogin, () => _updateState(() => _isLogin = true)),
                  _tab(
                    'Daftar',
                    !_isLogin,
                    () => _updateState(() => _isLogin = false),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _tab(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: active ? Colors.white : const Color(0xFF6B7069),
            ),
            child: Text(label),
          ),
        ),
      ),
    );
  }

  Widget _strengthSegments() {
    final s = _strength;
    final activeColor = switch (s) {
      0 || 1 => Colors.red,
      2 => _orange,
      3 => Colors.amber.shade700,
      _ => _forest,
    };
    return Row(
      children: List.generate(4, (i) {
        final filled = i < s;
        return Expanded(
          child: Container(
            height: 4,
            margin: EdgeInsets.only(right: i == 3 ? 0 : 6),
            decoration: BoxDecoration(
              color: filled ? activeColor : const Color(0xFFE5DDD4),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        );
      }),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool obscure = false,
    TextInputType? keyboard,
    Widget? suffix,
    void Function(String)? onChanged,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: _black,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboard,
          onChanged: onChanged,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              color: Color(0xFF9A9E96),
              fontWeight: FontWeight.w500,
            ),
            prefixIcon: Icon(icon, color: const Color(0xFF7B8078), size: 20),
            suffixIcon: suffix,
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: Color(0xFFDDD6CE), width: 1.2),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: Color(0xFFDDD6CE), width: 1.2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: _orange, width: 1.6),
            ),
          ),
        ),
      ],
    );
  }
}
