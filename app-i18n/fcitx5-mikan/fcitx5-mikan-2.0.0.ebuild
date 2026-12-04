# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{11..14} )

inherit meson python-any-r1

MOZC_COMMIT="26a0f5ee9fafebf8524598194390d5510a51000c"

DESCRIPTION="mikan Support for Fcitx5"
HOMEPAGE="https://github.com/mojyack/mikan"
SRC_URI="
	https://github.com/mojyack/mikan/releases/download/v${PV}/mikan-${PV}.tar.gz
	https://github.com/google/mozc/archive/${MOZC_COMMIT}.tar.gz -> mozc-${MOZC_COMMIT}.tar.gz
"
S="${WORKDIR}/mikan-${PV}"

LICENSE="MIT BSD"
SLOT="0"
KEYWORDS="amd64 arm64"

DEPEND="
	>=app-i18n/fcitx-5.1.11
"
RDEPEND="${DEPEND}"
BDEPEND="
	${PYTHON_DEPS}
	sys-apps/miscfiles
"

src_prepare() {
	default
	ln -s "${WORKDIR}/mozc-${MOZC_COMMIT}" dictionary/mozc || die
}

src_configure() {
	local emesonargs=(
		--libdir "$(get_libdir)/fcitx5"
	)
	meson_src_configure
}

src_compile() {
	meson_src_compile

	# same as dictionary/build.sh, without fetching mozc
	cd dictionary || die
	mkdir -p source/system dic || die
	${EPYTHON} ./convert-mozc-emoji.py || die

	local mozc_dic=mozc/src/data/dictionary_oss
	local noun_id sahen_id
	noun_id=$(grep -m1 ' 名詞,一般,\*,\*,\*,\*,\*$' ${mozc_dic}/id.def | cut -d' ' -f1) || die
	sahen_id=$(grep -m1 ' 名詞,サ変接続,\*,\*,\*,\*,\*$' ${mozc_dic}/id.def | cut -d' ' -f1) || die
	"${BUILD_DIR}"/mikan-dict-compile dic/system.dic \
		-m ${mozc_dic}/connection_single_column.txt \
		-i ${mozc_dic}/id.def \
		-u ${noun_id},${noun_id},8000 \
		-s ${sahen_id} \
		${mozc_dic}/dictionary*.txt source/system/emoji.csv || die

	# words may be gzipped with USE=minimal
	zcat -f "${BROOT}"/usr/share/dict/words | grep -xE '[A-Za-z]+' | tr A-Z a-z | sort -u > dic/english.txt
	assert
}

src_install() {
	meson_src_install

	insinto /usr/share/mikan-im/dic
	doins dictionary/dic/system.dic dictionary/dic/english.txt
}
