"""Static red-flag rules for Dart sources. See .claude/rules/red-flags.md."""
from __future__ import annotations

import json
import posixpath
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BASELINE = ROOT / ".claude/guard/baseline.json"
GENERATED = (".g.dart", ".freezed.dart", ".config.dart", ".gen.dart")
TOKEN_HOMES = ("lib/src/config/", "lib/src/core/shared/extensions/")
OPTIONAL = "app_notifications|app_remote_config|app_webview|app_maps|app_socket"
MAX_LINES = 400

TOKEN = re.compile(r"""//[^\n]*|/\*.*?\*/|'''.*?'''|\"\"\".*?\"\"\"|'(?:\\.|[^'\\\n])*'|"(?:\\.|[^"\\\n])*\"""", re.S)


def strip_comments(src: str, blank_strings: bool = False) -> str:
    """Removes comments (and optionally string bodies) keeping line numbers."""

    def repl(m):
        t = m.group(0)
        if t.startswith(("//", "/*")):
            return "\n" * t.count("\n")
        if blank_strings:
            return t[0] + "\n" * t.count("\n") + t[0]
        return t

    return TOKEN.sub(repl, src)


def scope(path: str) -> dict:
    feature = re.match(r"lib/src/features/([^/]+)/", path)
    return {
        "feature": feature.group(1) if feature else None,
        "ui": bool(feature and "/presentation/" in path) or path.startswith("lib/src/core/widgets/"),
        "tokens": path.startswith(TOKEN_HOMES),
    }


# id -> (where, regex over code without comments and string bodies, message)
CODE_RULES = [
    ("physical-direction", "all",
     r"EdgeInsets\.(?:only|fromLTRB)\s*\(|\b(?:Alignment\.\w*(?:Left|Right)|TextAlign\.(?:left|right))\b",
     "Use directional APIs (EdgeInsetsDirectional, AlignmentDirectional, TextAlign.start/end)."),
    ("forced-direction", "not-tokens", r"\bTextDirection\.(?:rtl|ltr)\b",
     "Direction comes from the locale; never force it on a screen."),
    ("raw-color", "not-tokens", r"\bColor\s*\(\s*0x|\bColor\.from\w+\(|\bColors\.(?!transparent\b)\w+",
     "Use AppColors tokens."),
    ("material-icon", "ui", r"\b(?:Cupertino)?Icons\.\w+",
     "Use exported assets through AppAssets + IconWidget."),
    ("raw-size", "feature-ui",
     r"\b(?:EdgeInsets(?:Directional)?\.\w+\([^()]*?(?<![\w.])[1-9]\d*(?:\.\d+)?(?![\w.])"
     r"|SizedBox\(\s*(?:height|width)\s*:\s*[1-9]"
     r"|(?:BorderRadius|Radius)\.circular\(\s*[1-9]"
     r"|fontSize\s*:\s*[1-9])",
     "Use AppSize/AppPadding/AppCircular/FontSizeManager tokens."),
    ("raw-widget", "feature-ui",
     r"(?<![\w.])(?:ElevatedButton|FilledButton|OutlinedButton|TextFormField|TextField|DropdownButton\w*)(?:\.\w+)?\s*(?:<[^>()]*>)?\(",
     "Use AppButton / DefaultTextField / AppDropdown."),
    ("raw-dialog", "feature-ui",
     r"(?<![\w.])(?:showDialog|showGeneralDialog|showModalBottomSheet|showCupertinoModalPopup|AlertDialog|SimpleDialog|CupertinoAlertDialog|showDatePicker)(?:\.\w+)?\s*(?:<[^>()]*>)?\(",
     "Use showCustomDialog / showDefaultBottomSheet / showAdaptiveAlert / showCustomDatePicker."),
    ("raw-page", "feature-ui", r"(?<![\w.])(?:Scaffold|CircleAvatar)\s*\(",
     "Use AppPageShell / CustomAvatar."),
    ("raw-image", "feature-ui", r"\b(?:Image\.(?:asset|network|file)|SvgPicture\.\w+)\s*\(",
     "Use AppMedia / IconWidget."),
    ("build-method", "ui", r"(?m)^\s*(?:static\s+)?(?:List<Widget>|Widget|PreferredSizeWidget)\??\s+_\w+\s*\(",
     "No Widget _buildX() methods: extract a widget class."),
    ("set-state", "ui", r"\bsetState\s*\(",
     "Use Cubit or ValueNotifier + ValueListenableBuilder."),
    ("tab-cache", "ui", r"\b(?:IndexedStack|AutomaticKeepAliveClientMixin)\b",
     "No tab cache: each selection rebuilds and re-fetches."),
    ("print", "not-tokens", r"(?<![\w.])print\s*\(", "No print(); use the redacted debug logger."),
    ("refresh-indicator", "feature-ui", r"\bRefreshIndicator(?:\.\w+)?\s*\(",
     "AsyncBlocBuilder / PaginatedListWidget already refresh (throttled)."),
    ("own-state", "feature-ui",
     r"\b(?:sealed|abstract)\s+(?:base\s+|final\s+|interface\s+)?class\s+\w*(?:State|Cubit|Bloc)\b"
     r"|\b(?:bool|String\??|Failure\??|Object\??|Exception\??)\s+_?(?:isLoading|isLoadingMore|hasError|errorMessage|error|failure)\b\s*(?:;|=(?!=)|,)",
     "Screen state goes through core/state (AsyncCubit, PaginatedAsyncCubit): .claude/rules/state.md."),
    ("own-state-view", "feature-ui", r"\b(?:FutureBuilder|StreamBuilder|CircularProgressIndicator)\b",
     "Use AsyncBlocBuilder / PaginatedListWidget for loading, data and errors: .claude/rules/state.md."),
    ("direct-io", "feature-ui", r"\b(?:Dio|LocalCache)\b",
     "Presentation goes through use cases, never Dio or LocalCache."),
    ("unsafe-parse", "data", r"\b(?:int|double|num|DateTime)\.parse\s*\(",
     "Parse backend values with JsonGetters / tryParse."),
]


def applies(where: str, path: str, s: dict) -> bool:
    return {
        "all": True,
        "not-tokens": not s["tokens"],
        "ui": s["ui"],
        "feature-ui": bool(s["ui"] and s["feature"]),
        "data": "/data/" in path,
    }[where]


def package_name() -> str:
    pubspec = ROOT / "pubspec.yaml"
    found = re.search(r"(?m)^name: (\S+)", pubspec.read_text()) if pubspec.is_file() else None
    return found.group(1) if found else ""


def import_violations(path: str, code: str):
    s = scope(path)
    for m in re.finditer(r"(?m)^\s*(?:import|export)\s+['\"]([^'\"]+)['\"]", code):
        uri, line = m.group(1), code.count("\n", 0, m.start(1)) + 1
        if uri.startswith(f"package:{package_name()}/"):
            if path.startswith("lib/"):
                yield line, "relative-import", f"import the app's own files relatively: {uri}"
            target = "lib/" + uri.split("/", 1)[1]
        elif ":" in uri:
            target = uri
        else:
            target = posixpath.normpath(posixpath.join(posixpath.dirname(path), uri))
        other = re.match(r"lib/src/features/([^/]+)/", target)
        if "/domain/" in path and s["feature"] and (
            re.match(r"package:(flutter|dio|hive\w*|flutter_bloc)/", target)
            or "/presentation/" in target or "/data/" in target
        ):
            yield line, "arch-domain", f"domain must stay pure Dart, imports {uri}"
        if s["feature"] and "/presentation/" in path and (
            (other and "/data/" in target) or target.startswith("package:dio/")
        ):
            yield line, "arch-presentation", f"presentation must go through domain, imports {uri}"
        if s["feature"] and "/data/" in path and other and "/presentation/" in target:
            yield line, "arch-data", f"data must not import presentation: {uri}"
        if s["feature"] and other and other.group(1) != s["feature"]:
            yield line, "arch-cross-feature", f"feature imports another feature: {uri}"
        if path.startswith("lib/src/core/") and other and "service_locators" not in path:
            yield line, "arch-core", f"core must not import features: {uri}"
        if re.match(rf"package:({OPTIONAL})/", target) or target.startswith("package:awesome_notifications/"):
            yield line, "optional-package", f"root must not depend on {uri}"


# A feature widget named like a shared one must be built on it. Every widget in
# lib/src/core/widgets is listed here or in LAYOUT (reuse_coverage_violations).
REBUILT = {
    r"Button": ("AppButton", "AnimatedButton"),
    r"Badge|BadgeIcon": ("BadgeIconWidget",),
    r"TextField|TextInput|InputField|SearchField|SearchBar": ("DefaultTextField",),
    r"Dropdown|DropDown": ("AppDropdown", "DropdownLayout", "DropdownCheckbox", "DropdownConfirmButton",
                           "DropdownDragHandle", "DropdownItemTile", "DropdownRadio",
                           "DropdownSheetContainer", "DropdownSheetHeader"),
    r"Carousel|(?<!Range)(?<!Price)Slider": ("CustomImageCarousel",),
    r"Dialog|Alert|PopUp|Popup": ("showCustomDialog", "showAdaptiveAlert", "successDialog",
                                   "SuccessDialogBody", "showConfirmDialog", "ConfirmDialogBody", "visitorDialog", "VisitorBody"),
    r"BottomSheet|Sheet": ("showDefaultBottomSheet", "showAppModalBottomSheet", "showAppTopModalSheet",
                           "UnAuthenticatedBottomSheet", "UnauthenticatedSheetPresenter"),
    r"Avatar": ("CustomAvatar", "CachedImage", "ImageFallback"),
    r"Image|Photo|Icon|VideoPlayer|VideoView": ("CachedImage", "AppMedia", "IconWidget",
                                                "AppMediaVideoView", "AppMediaViewerPage"),
    r"ImagePicker|PhotoPicker": ("AppImagePickerField",),
    r"DatePicker": ("showCustomDatePicker",),
    r"Otp|OTP|OtpField|PinField": ("AppOtpField", "OtpResendRow"),
    r"NavigationBar|NavBar|BottomBar": ("CustomNavigationBar",),
    r"ErrorView|Error|EmptyView|EmptyState|StateView|LoadingView": ("AppStateView", "AppErrorHandler",
                                                                  "ExceptionView", "DefaultErrorBody"),
    r"Html|HtmlView": ("CustomHtmlWidget",),
    r"Validator": ("CustomWidgetValidator",),
    r"OfflineBanner|SyncBanner": ("OfflineSyncBanner",),
    r"Price|PriceText": ("RiyalPriceText",),
    r"AppBar|PageShell|PageScaffold": ("AppPageShell",),
    r"Toast|SnackBar|Snackbar": ("MessageUtils",),
}
# Wrappers with no look of their own, which no feature name can stand for.
LAYOUT = {"AppAdaptiveList", "AppContentBound", "AppScreenScale", "AppScrollableFill"}
DECLARED = re.compile(r"\bclass\s+(\w+)\s+extends\s+(?:Stateless|Stateful)Widget\b")
SHARED_WIDGET = re.compile(r"(?m)^class\s+([A-Z]\w*)(?:<[^>{]*>)?\s+extends\s+(?:Stateless|Stateful)Widget\b"
                           r"|^(?:Future<[^\n]*?>\??\s+)(show\w+|\w+Dialog)(?:<\w+>)?\(")


def rebuilt_widgets(code: str):
    for m in DECLARED.finditer(code):
        name = re.sub(r"Widget$", "", m.group(1))
        for suffix, shared in REBUILT.items():
            if re.search(rf"(?:{suffix})$", name):
                if not any(re.search(rf"\b{used}\b", code) for used in shared):
                    yield (code.count("\n", 0, m.start()) + 1, "rebuilt-widget",
                           f"{m.group(1)}: restyle or extend {' / '.join(shared[:3])} (.claude/rules/reuse.md).")
                break


def reuse_coverage_violations() -> list:
    """A shared widget the check does not know could be rebuilt unnoticed."""
    known = LAYOUT.union(*REBUILT.values())
    out = []
    for path in sorted((ROOT / "lib/src/core/widgets").rglob("*.dart")):
        for m in SHARED_WIDGET.finditer(strip_comments(path.read_text(encoding="utf-8"), blank_strings=True)):
            name = m.group(1) or m.group(2)
            if name not in known:
                out.append(f"{path.relative_to(ROOT).as_posix()}: [reuse-coverage] Add {name} to REBUILT "
                           "(or LAYOUT) in .claude/guard/rules.py, or ask the owner.")
    return out


def scan_text(path: str, src: str):
    """Yields (line, rule, message) for one Dart file."""
    s = scope(path)
    with_strings = strip_comments(src)
    code = strip_comments(src, blank_strings=True)
    yield from import_violations(path, with_strings)
    for rule, where, pattern, message in CODE_RULES:
        if applies(where, path, s):
            for m in re.finditer(pattern, code):
                start = m.start() + len(m.group(0)) - len(m.group(0).lstrip())
                yield code.count("\n", 0, start) + 1, rule, message
    if s["ui"] and s["feature"]:
        yield from rebuilt_widgets(code)
        literal = (r"(?:\bText\(\s*|\b(?:title|label|labelText|hint|hintText|message|subtitle)\s*:\s*)"
                   r"(['\"])((?:\\.|(?!\1)[^\\\n])*)\1")
        for m in re.finditer(literal, with_strings):
            visible = re.sub(r"\$\{[^}]*\}|\$\w+", "", m.group(2))
            if re.search(r"[A-Za-z\u0600-\u06FF]{2,}", visible):
                yield (with_strings.count("\n", 0, m.start()) + 1, "hardcoded-text",
                       "Use LocaleKeys (add the key to ar.json and en.json, then make generate).")
    for i, text in enumerate(src.splitlines(), 1):
        if re.search(r"//\s*ignore(?:_for_file)?\s*:", text):
            yield i, "lint-suppression", "Fix the lint instead of suppressing it."
    total = len(src.splitlines())
    if total > MAX_LINES:
        yield MAX_LINES + 1, "file-too-long", f"File has {total} lines (max {MAX_LINES}). Split it."


def dart_files():
    for f in sorted((ROOT / "lib").rglob("*.dart")):
        if not f.name.endswith(GENERATED):
            yield f.relative_to(ROOT).as_posix()


def scan(paths) -> dict:
    found = {}
    for path in paths:
        src = (ROOT / path).read_text(encoding="utf-8")
        for line, rule, message in scan_text(path, src):
            found.setdefault(f"{path}|{rule}", []).append((line, message))
    return found


def translation_violations() -> list:
    def keys(node, prefix=""):
        for k, v in node.items():
            if isinstance(v, dict):
                yield from keys(v, f"{prefix}{k}.")
            else:
                yield prefix + k

    files = [ROOT / "assets/translations" / n for n in ("ar.json", "en.json")]
    if not all(f.exists() for f in files):
        return []
    try:
        ar, en = (set(keys(json.loads(f.read_text(encoding="utf-8")))) for f in files)
    except ValueError as error:
        return [f"assets/translations: invalid JSON ({error})"]
    return [f"assets/translations: key '{k}' is missing from {'en' if k in ar else 'ar'}.json"
            for k in sorted(ar ^ en)]


INTEGRATIONS = ROOT / ".claude/integrations.json"
KNOWN_DEPS = ROOT / ".claude/guard/dependencies.json"


def dependencies() -> set:
    names = set()
    for spec in [ROOT / "pubspec.yaml", *sorted(ROOT.glob("packages/*/pubspec.yaml"))]:
        if not spec.is_file():
            continue
        section = None
        for line in spec.read_text(encoding="utf-8").splitlines():
            if line and not line[0].isspace() and not line.startswith("#"):
                section = line.split(":")[0]
            elif section in ("dependencies", "dev_dependencies", "dependency_overrides"):
                entry = re.match(r"  ([A-Za-z0-9_]+):", line)
                if entry:
                    names.add(entry.group(1))
    return names


def integration_violations() -> list:
    """A dependency added after the base needs the official docs it was built from."""
    if not KNOWN_DEPS.exists():
        return []
    added = sorted(dependencies() - set(json.loads(KNOWN_DEPS.read_text())))
    try:
        records = json.loads(INTEGRATIONS.read_text()) if INTEGRATIONS.exists() else {}
    except ValueError as error:
        return [f".claude/integrations.json: invalid JSON ({error})"]
    out = []
    for name in added:
        record = records.get(name) or {}
        if not (str(record.get("docs", "")).startswith("https://")
                and re.fullmatch(r"\d{4}-\d{2}-\d{2}", str(record.get("checked", "")))):
            out.append(f"pubspec: [integration-docs] '{name}' is new. Read its latest official docs, then add "
                       f'"{name}": {{"docs": "https://...", "checked": "YYYY-MM-DD"}} to .claude/integrations.json')
    return out


def data_layer_violations() -> list:
    out = []
    for feature in sorted((ROOT / "lib/src/features").glob("*")):
        names = [f.name for f in feature.rglob("*.dart")]
        if any("remote_data_source" in n for n in names) and not any("local_data_source" in n for n in names):
            out.append(f"lib/src/features/{feature.name}: [local-data] has a remote data source but no local one "
                       "(.claude/rules/data-and-requests.md)")
    return out


SECRETS = re.compile(
    r"AIza[0-9A-Za-z_\-]{35}|\bsk_(?:live|test)_[0-9A-Za-z]{16,}|-----BEGIN [A-Z ]*PRIVATE KEY-----"
    r"|(?i:(?:api[_-]?key|secret|app[_-]?sign|app[_-]?certificate|server[_-]?key)\b[\"']?\s*[:=]\s*[\"']"
    r"[A-Za-z0-9_\-+/]{16,}[\"'])"
)
SECRET_PLACES = ("lib/**/*.dart", "android/**/*.xml", "android/**/*.kts", "android/**/*.gradle",
                 "android/**/*.properties", "android/**/*.kt", "ios/**/*.swift", "ios/**/*.m",
                 "ios/**/*.plist", "ios/**/*.xcconfig", "ios/**/*.pbxproj", ".github/**/*.yml",
                 "env/*.example")
# Git-ignored files the platform tools write or the developer fills locally.
SECRET_SKIP = ("/build/", "/ephemeral/", "GoogleService-Info.plist", "google-services.json",
               "local.properties", "key.properties", "keystore.properties")


def secret_violations() -> list:
    out = []
    for pattern in SECRET_PLACES:
        for f in sorted(ROOT.glob(pattern)):
            path = f.relative_to(ROOT).as_posix()
            if any(skip in f"/{path}" for skip in SECRET_SKIP):
                continue
            for number, line in enumerate(f.read_text(encoding="utf-8", errors="ignore").splitlines(), 1):
                if SECRETS.search(line):
                    out.append(f"{path}: [hardcoded-key] line {number}: keys go in env/<flavor>.env "
                               "(.claude/rules/project.md)")
    return out


def new_violations(paths=None) -> list:
    """Violations above the accepted baseline, as printable lines."""
    baseline = json.loads(BASELINE.read_text()) if BASELINE.exists() else {}
    out = []
    for key, hits in scan(paths if paths is not None else list(dart_files())).items():
        allowed = baseline.get(key, 0)
        if len(hits) > allowed:
            path, rule = key.split("|")
            lines = ", ".join(str(line) for line, _ in hits)
            messages = " ".join(dict.fromkeys(m for _, m in hits))
            note = f" ({len(hits) - allowed} new; {allowed} older ones are accepted)" if allowed else ""
            out.append(f"{path}: [{rule}] {messages} line(s) {lines}{note}")
    return out + translation_violations() + integration_violations() + data_layer_violations() + secret_violations() + reuse_coverage_violations()


def write_baseline() -> int:
    data = {key: len(hits) for key, hits in sorted(scan(dart_files()).items())}
    BASELINE.write_text(json.dumps(data, indent=2) + "\n")
    return sum(data.values())
