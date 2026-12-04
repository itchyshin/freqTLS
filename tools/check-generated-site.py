#!/usr/bin/env python3
"""Check every generated freqTLS HTML page and its local references."""

from __future__ import annotations

import argparse
import json
import re
import sys
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlsplit


class PageScan(HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.links: list[str] = []
        self.anchors: list[str] = []
        self.assets: list[str] = []
        self.images: list[tuple[str, str | None]] = []
        self.ids: set[str] = set()
        self.has_title = False
        self.has_language = False
        self.skip_links: list[str] = []
        self.redirect_target: str | None = None
        self.main_headings: list[int] = []
        self.in_main = False
        self.warning_count = 0

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        attr = dict(attrs)
        element_id = attr.get("id")
        if element_id:
            self.ids.add(element_id)
        if tag in {"a", "area", "link"} and attr.get("href"):
            self.links.append(attr["href"] or "")
        if tag == "a" and attr.get("href"):
            self.anchors.append(attr["href"] or "")
            if "visually-hidden-focusable" in (attr.get("class") or "").split():
                self.skip_links.append(attr["href"] or "")
        if tag == "html":
            self.has_language = bool((attr.get("lang") or "").strip())
        if tag == "main":
            self.in_main = True
        if self.in_main and tag in {"h1", "h2", "h3", "h4", "h5", "h6"}:
            self.main_headings.append(int(tag[1]))
        if tag in {"img", "source"}:
            src = attr.get("src")
            srcset = attr.get("srcset")
            if src:
                if tag == "img":
                    self.images.append((src, attr.get("alt")))
                else:
                    self.assets.append(src)
            if srcset:
                for candidate in srcset.split(","):
                    candidate_src = candidate.strip().split()[0]
                    if candidate_src:
                        self.assets.append(candidate_src)
        if tag == "script" and attr.get("src"):
            self.assets.append(attr["src"] or "")
        if tag == "title":
            self.has_title = True
        if tag == "meta" and (attr.get("http-equiv") or "").lower() == "refresh":
            self.redirect_target = re.sub(
                r"^\s*0\s*;\s*url\s*=\s*", "", attr.get("content") or "", flags=re.I
            ).strip()
        if tag == "aside" and element_id == "freqtls-experimental-warning":
            self.warning_count += 1


    def handle_endtag(self, tag: str) -> None:
        if tag == "main":
            self.in_main = False


def is_external(value: str) -> bool:
    parsed = urlsplit(value)
    return bool(parsed.scheme or parsed.netloc) or value.startswith(
        ("data:", "javascript:", "mailto:", "tel:")
    )


def local_target(root: Path, page: Path, value: str) -> tuple[Path, str]:
    parsed = urlsplit(value)
    raw_path = unquote(parsed.path)
    if not raw_path:
        target = page
    elif raw_path.startswith("/"):
        target = root / raw_path.lstrip("/")
    else:
        target = page.parent / raw_path
    target = target.resolve()
    if target.is_dir():
        target = target / "index.html"
    if not target.exists() and not target.suffix:
        html_target = target.with_suffix(".html")
        if html_target.exists():
            target = html_target
    return target, unquote(parsed.fragment)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("site", nargs="?", default="pkgdown-site")
    args = parser.parse_args()
    root = Path(args.site).resolve()
    if not root.is_dir():
        parser.error(f"site directory does not exist: {root}")

    pages = sorted(root.rglob("*.html"))
    scans: dict[Path, PageScan] = {}

    def scan(path: Path) -> PageScan:
        if path not in scans:
            result = PageScan()
            result.feed(path.read_text(encoding="utf-8", errors="replace"))
            scans[path] = result
        return scans[path]

    for page in pages:
        scan(page)

    errors: list[str] = []
    for page, current in scans.items():
        relative_page = page.relative_to(root)
        if not current.has_title:
            errors.append(f"{relative_page}: missing <title>")
        if not current.has_language:
            errors.append(f"{relative_page}: missing page language")
        if (
            current.redirect_target is not None
            and current.redirect_target not in current.anchors
        ):
            errors.append(f"{relative_page}: redirect has no fallback link")
        if relative_page == Path("404.html") and (
            "#main" not in current.skip_links or "main" not in current.ids
        ):
            errors.append("404.html: skip link must target the local main content")
        if current.warning_count != 1:
            errors.append(
                f"{relative_page}: expected one experimental warning, "
                f"found {current.warning_count}"
            )

        for value in current.links + current.assets:
            if is_external(value):
                continue
            target, fragment = local_target(root, page, value)
            if not target.exists():
                errors.append(f"{relative_page}: missing local target {value}")
                continue
            if fragment and target.suffix.lower() == ".html":
                target_scan = scan(target)
                if fragment not in target_scan.ids:
                    errors.append(
                        f"{relative_page}: missing local fragment {value}"
                    )

        for src, alt in current.images:
            target, _ = local_target(root, page, src)
            if not is_external(src) and not target.exists():
                errors.append(f"{relative_page}: missing image {src}")
            # The pkgdown theme logo is intentionally decorative; scientific
            # figures and other content images need meaningful alt text.
            if (alt is None or not alt.strip()) and Path(urlsplit(src).path).name != "logo.png":
                errors.append(f"{relative_page}: image has no alt text: {src}")

    internal_pages = ["AGENTS.html", "CLAUDE.html", "SPEC.html"]
    for name in internal_pages:
        if (root / name).exists():
            errors.append(f"internal document leaked into site: {name}")

    for name in ("search.json", "sitemap.xml", "llms.txt"):
        path = root / name
        if not path.exists():
            continue
        text = path.read_text(encoding="utf-8", errors="replace").lower()
        for term in ("agents.html", "claude.html", "spec.html", "case-study-shrimp"):
            if term in text:
                errors.append(f"{name}: internal or legacy discovery term {term}")
        if name == "search.json":
            try:
                entries = json.loads(text)
            except json.JSONDecodeError as error:
                errors.append(f"search.json: invalid JSON: {error}")
            else:
                for entry in entries:
                    if not isinstance(entry.get("path"), str) or not entry["path"]:
                        errors.append("search.json: entry has a missing path")
                        break

    article_index = root / "articles" / "index.html"
    if article_index.exists():
        text = article_index.read_text(encoding="utf-8", errors="replace").lower()
        if "legacy notices" in text or "case-study-shrimp.html" in text:
            errors.append("articles/index.html: legacy article is discoverable")
        headings = scans[article_index].main_headings
        if any(after > before + 1 for before, after in zip(headings, headings[1:])):
            errors.append("articles/index.html: heading levels skip a level")

    search_script = root / "pkgdown.js"
    if search_script.exists() and re.search(
        r"""event\.key\s*===?\s*['"]/['"]""", search_script.read_text(encoding="utf-8")
    ):
        errors.append("pkgdown.js: global bare slash search shortcut")

    image_count = sum(len(current.images) for current in scans.values())
    print(f"HTML_PAGES={len(pages)}")
    print(f"IMAGES_CHECKED={image_count}")
    if errors:
        for error in errors:
            print(f"ERROR: {error}", file=sys.stderr)
        return 1
    print("PKGDOWN_SITE_LINKS_ACCESSIBILITY_OK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
