// Native Godot regression for the positive size limit, which has no GDScript binding.
// To run in a tests=yes checkout, copy this file to tests/scene before building
// and run the editor with --headless --test --test-case='*Streamed CTEX*'.
#include "core/io/file_access.h"
#include "core/io/image.h"
#include "scene/resources/compressed_texture.h"
#include "tests/test_macros.h"
#include "tests/test_utils.h"

TEST_FORCE_LINK(test_stream_mips)

TEST_CASE("[Image] Streamed CTEX selects and assembles the exact retained levels") {
	const String path = TestUtils::get_temp_path("streamed_image.bin");
	for (bool with_mips : { false, true }) {
		Ref<FileAccess> out = FileAccess::open(path, FileAccess::WRITE);
		REQUIRE(out.is_valid());
		out->store_32(CompressedTexture2D::DATA_FORMAT_PNG);
		out->store_16(17);
		out->store_16(9);
		out->store_32(with_mips ? 4 : 0);
		out->store_32(Image::FORMAT_RGBA8);

		Vector<Ref<Image>> expected;
		int w = 17;
		int h = 9;
		for (int i = 0; i <= (with_mips ? 4 : 0); i++) {
			Ref<Image> level = Image::create_empty(w, h, false, Image::FORMAT_RGB8);
			level->fill(Color::hex(0x13305bff + (i << 24)));
			const Vector<uint8_t> encoded = Image::png_packer(level);
			REQUIRE_FALSE(encoded.is_empty());
			out->store_32(encoded.size());
			out->store_buffer(encoded);
			level->convert(Image::FORMAT_RGBA8);
			expected.push_back(level);
			w = MAX(1, w >> 1);
			h = MAX(1, h >> 1);
		}
		out.unref();

		for (int limit : { 0, 64, 9, 4, 1 }) {
			Ref<FileAccess> file = FileAccess::open(path, FileAccess::READ);
			Ref<Image> result = CompressedTexture2D::load_image_from_file(file, limit);
			REQUIRE(result.is_valid());
			// 17x9 -> 8x4 -> 4x2 -> 2x1 -> 1x1. A standalone image has no smaller level.
			const int first = !with_mips || limit == 0 || limit == 64 ? 0 : (limit == 9 ? 1 : (limit == 4 ? 2 : 4));
			CHECK(result->get_size() == expected[first]->get_size());
			CHECK(result->get_mipmap_count() == expected.size() - first - 1);
			Vector<uint8_t> bytes;
			for (int i = first; i < expected.size(); i++) {
				bytes.append_array(expected[i]->get_data());
			}
			CHECK(result->get_data() == bytes);
			CHECK(file->get_position() == file->get_length());
		}
	}
}
