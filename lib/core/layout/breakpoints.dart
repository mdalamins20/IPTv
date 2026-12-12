enum ScreenSize { compact, medium, expanded }

ScreenSize screenSizeOf(double width) => width < 600
    ? ScreenSize.compact
    : (width < 1024 ? ScreenSize.medium : ScreenSize.expanded);

const double kContentMaxWidth = 1600;
const double kSidebarWidth = 248;
