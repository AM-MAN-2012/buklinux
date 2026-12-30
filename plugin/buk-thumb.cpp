// 부키 창 미리보기: IPC "buk/thumbnail" {id, path} 로 창 하나를 PNG 로 저장합니다.
#include <algorithm>
#include <vector>
#include <cairo.h>
#include <drm_fourcc.h>
#include <wayfire/plugin.hpp>
#include <wayfire/core.hpp>
#include <wayfire/view.hpp>
#include <wayfire/render.hpp>
#include <wayfire/nonstd/wlroots-full.hpp>
#include <wayfire/plugins/common/shared-core-data.hpp>
#include <wayfire/plugins/ipc/ipc-helpers.hpp>

class buk_thumb_t : public wf::plugin_interface_t
{
    wf::shared_data::ref_ptr_t<wf::ipc::method_repository_t> repo;

    static void save(wayfire_view view, const std::string& path, int width, int height)
    {
        wf::auxilliary_buffer_t buffer;
        view->take_snapshot(buffer);
        wlr_buffer *raw = buffer.get_buffer();
        if (!raw || raw->width <= 0 || raw->height <= 0)
        {
            throw wf::ipc::ipc_method_exception_t("empty view");
        }

        wlr_texture *texture = wlr_texture_from_buffer(wf::get_core().renderer, raw);
        if (!texture)
        {
            throw wf::ipc::ipc_method_exception_t("no texture");
        }

        const int w = texture->width, h = texture->height;
        std::vector<uint8_t> pixels((size_t)w * h * 4);
        wlr_texture_read_pixels_options options{};
        options.data   = pixels.data();
        options.format = DRM_FORMAT_ARGB8888;
        options.stride = (uint32_t)w * 4;
        const bool ok = wlr_texture_read_pixels(texture, &options);
        wlr_texture_destroy(texture);
        if (!ok)
        {
            throw wf::ipc::ipc_method_exception_t("cannot read pixels");
        }

        // 비율을 지키며 width x height 안에 들어가게 줄임
        const double scale = std::min({1.0, (double)width / w, (double)height / h});
        const int tw = std::max(1, (int)(w * scale)), th = std::max(1, (int)(h * scale));
        cairo_surface_t *source = cairo_image_surface_create_for_data(pixels.data(), CAIRO_FORMAT_ARGB32, w, h, w * 4);
        cairo_surface_t *target = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, tw, th);
        cairo_t *cr = cairo_create(target);
        cairo_scale(cr, scale, scale);
        cairo_set_source_surface(cr, source, 0, 0);
        cairo_pattern_set_filter(cairo_get_source(cr), CAIRO_FILTER_GOOD);
        cairo_paint(cr);
        cairo_destroy(cr);
        const cairo_status_t status = cairo_surface_write_to_png(target, path.c_str());
        cairo_surface_destroy(target);
        cairo_surface_destroy(source);
        if (status != CAIRO_STATUS_SUCCESS)
        {
            throw wf::ipc::ipc_method_exception_t("cannot write png");
        }
    }

  public:
    void init() override
    {
        repo->register_method("buk/thumbnail", [] (wf::json_t data)
        {
            const auto id   = wf::ipc::json_get_uint64(data, "id");
            const auto path = wf::ipc::json_get_string(data, "path");
            auto view = wf::ipc::find_view_by_id((uint32_t)id);
            if (!view || !view->is_mapped())
            {
                throw wf::ipc::ipc_method_exception_t("no such view");
            }

            save(view, path, 480, 320);
            return wf::ipc::json_ok();
        });
    }

    void fini() override
    {
        repo->unregister_method("buk/thumbnail");
    }
};

DECLARE_WAYFIRE_PLUGIN(buk_thumb_t);
