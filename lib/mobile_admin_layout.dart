import 'package:flutter/material.dart';

class MobileAdminLayout extends StatelessWidget {
  final Widget child;
  final Widget sidebar;

  const MobileAdminLayout({
    super.key,
    required this.child,
    required this.sidebar,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 700) return child;

        final double drawerWidth = constraints.maxWidth < 300
            ? constraints.maxWidth * .88
            : constraints.maxWidth < 380
                ? constraints.maxWidth * .84
                : 300.0;

        final bool compact = constraints.maxWidth < 360;

        return Scaffold(
          backgroundColor: const Color(0xFFF7FBFE),
          drawerEnableOpenDragGesture: true,
          drawer: Drawer(
            width: drawerWidth,
            backgroundColor: const Color(0xFFF7FBFE),
            child: SafeArea(
              child: sidebar,
            ),
          ),
          body: SafeArea(
            child: Builder(
              builder: (innerContext) => Column(
                children: [
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 56),
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 4 : 8,
                      vertical: 4,
                    ),
                    decoration: const BoxDecoration(
                      color: Color(0xFF071B34),
                      border: Border(
                        bottom: BorderSide(
                          color: Color(0x3320D9D0),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Open menu',
                          onPressed: () =>
                              Scaffold.of(innerContext).openDrawer(),
                          padding: EdgeInsets.all(compact ? 6 : 8),
                          constraints: const BoxConstraints(
                            minWidth: 40,
                            minHeight: 44,
                          ),
                          icon: const Icon(
                            Icons.menu_rounded,
                            color: Color(0xFF16E6F4),
                            size: 27,
                          ),
                        ),
                        SizedBox(width: compact ? 4 : 8),
                        const Expanded(
                          child: Text(
                            'MARKAZ SANABILUL ULOOM',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        SizedBox(width: compact ? 4 : 8),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SizedBox(
                      width: double.infinity,
                      child: child,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
