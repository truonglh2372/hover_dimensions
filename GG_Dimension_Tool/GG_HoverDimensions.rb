require 'sketchup.rb'
require 'extensions.rb'

module GGDimensionTool
  module HoverDimensions
    class HoverDimensionsTool
      def initialize
        @model = Sketchup.active_model
        @hover_entity = nil
        @bbox = nil
        @dimensions = nil
      end

      def activate
        @model = Sketchup.active_model
      end

      def deactivate(view)
        @hover_entity = nil
        @bbox = nil
        @dimensions = nil
      end

      def onMouseMove(flags, x, y, view)
        pick_helper = view.pick_helper
        pick_helper.do_pick(x, y)
        entity = pick_helper.best_picked

        unless entity.is_a?(Sketchup::Group) || entity.is_a?(Sketchup::ComponentInstance)
          entity = nil
        end

        @hover_entity = entity
        update_world_data
        view.invalidate
      end

      def draw(view)
        return unless @hover_entity
        update_world_data
        return unless @bbox && @dimensions

        view.line_width = 4
        draw_axes(view)
        draw_dimensions(view)
      end

      private

      def draw_axes(view)
        transformation = @hover_entity.transformation
        origin = transformation.origin
        xaxis = transformation.xaxis
        yaxis = transformation.yaxis
        zaxis = transformation.zaxis

        length_x = @dimensions[0]
        length_y = @dimensions[1]
        length_z = @dimensions[2]

        scale = 1.1
        axis_length_x = length_x > 0 ? length_x * scale : 1.m
        axis_length_y = length_y > 0 ? length_y * scale : 1.m
        axis_length_z = length_z > 0 ? length_z * scale : 1.m

        x_end = origin.offset(xaxis, axis_length_x)
        y_end = origin.offset(yaxis, axis_length_y)
        z_end = origin.offset(zaxis, axis_length_z)

        draw_arrow(view, origin, x_end, Sketchup::Color.new(255, 0, 0))
        draw_arrow(view, origin, y_end, Sketchup::Color.new(0, 255, 0))
        draw_arrow(view, origin, z_end, Sketchup::Color.new(0, 0, 255))
      end

      def draw_dimensions(view)
        min = @bbox.min
        max = @bbox.max
        center = @bbox.center

        x1 = Geom::Point3d.new(min.x, center.y, center.z)
        x2 = Geom::Point3d.new(max.x, center.y, center.z)

        y1 = Geom::Point3d.new(center.x, min.y, center.z)
        y2 = Geom::Point3d.new(center.x, max.y, center.z)

        z1 = Geom::Point3d.new(center.x, center.y, min.z)
        z2 = Geom::Point3d.new(center.x, center.y, max.z)

        length_x = @dimensions[0]
        length_y = @dimensions[1]
        length_z = @dimensions[2]

        transformation = @hover_entity.transformation
        origin = transformation.origin
        xaxis = transformation.xaxis
        yaxis = transformation.yaxis
        zaxis = transformation.zaxis

        axis_length = axis_draw_length
        label_offset = axis_length * 0.7

        label_pos_x = origin.offset(xaxis, label_offset)
        label_pos_y = origin.offset(yaxis, label_offset)
        label_pos_z = origin.offset(zaxis, label_offset)

        screen_x = view.screen_coords(label_pos_x)
        screen_y = view.screen_coords(label_pos_y)
        screen_z = view.screen_coords(label_pos_z)

        origin_screen = view.screen_coords(origin)
        x_dir_screen = view.screen_coords(origin.offset(xaxis, 1.m))
        y_dir_screen = view.screen_coords(origin.offset(yaxis, 1.m))
        z_dir_screen = view.screen_coords(origin.offset(zaxis, 1.m))

        vx = Geom::Vector3d.new(x_dir_screen.x - origin_screen.x, x_dir_screen.y - origin_screen.y, 0)
        vy = Geom::Vector3d.new(y_dir_screen.x - origin_screen.x, y_dir_screen.y - origin_screen.y, 0)
        vz = Geom::Vector3d.new(z_dir_screen.x - origin_screen.x, z_dir_screen.y - origin_screen.y, 0)

        offset_px = 12.0

        px = Geom::Vector3d.new(-vx.y, vx.x, 0)
        py = Geom::Vector3d.new(-vy.y, vy.x, 0)
        pz = Geom::Vector3d.new(-vz.y, vz.x, 0)

        px.length = offset_px if px.length > 0
        py.length = offset_px if py.length > 0
        pz.length = offset_px if pz.length > 0

        screen_x = Geom::Point3d.new(screen_x.x + px.x, screen_x.y + px.y, screen_x.z)
        screen_y = Geom::Point3d.new(screen_y.x + py.x, screen_y.y + py.y, screen_y.z)
        screen_z = Geom::Point3d.new(screen_z.x + pz.x, screen_z.y + pz.y, screen_z.z)

        label_x = Sketchup.format_length(length_x)
        label_y = Sketchup.format_length(length_y)
        label_z = Sketchup.format_length(length_z)

        view.line_width = 1
        draw_label(view, screen_x, label_x)
        draw_label(view, screen_y, label_y)
        draw_label(view, screen_z, label_z)
      end

      def axis_draw_length
        return 1.m if @dimensions.nil?

        max_dimension = @dimensions.max
        return 1.m if max_dimension <= 0

        max_dimension * 0.5
      end

      def draw_arrow(view, start_point, end_point, color)
        view.drawing_color = color
        view.draw(GL_LINES, start_point, end_point)

        direction = start_point.vector_to(end_point)
        length = direction.length
        return if length == 0

        head_length = length * 0.2
        direction.length = head_length

        axis = direction.clone
        axis.length = 1.0

        up = Geom::Vector3d.new(0, 0, 1)
        up = Geom::Vector3d.new(0, 1, 0) if axis.parallel?(up)
        side = axis * up
        side.length = head_length * 0.5

        base = end_point.offset(direction.reverse)

        left_point = base.offset(side)
        right_point = base.offset(side.reverse)

        view.draw(GL_LINES, end_point, left_point)
        view.draw(GL_LINES, end_point, right_point)
      end

      def draw_label(view, screen_point, text)
        char_width = 10.0
        padding_x = 1.0
        padding_y = 1.0
        text_width = text.length * char_width
        box_width = text_width + padding_x * 2.0
        box_height = 16.0 + padding_y * 2.0

        cx = screen_point.x
        cy = screen_point.y

        left = cx - box_width * 0.5
        right = cx + box_width * 0.5
        top = cy - box_height * 0.5
        bottom = cy + box_height * 0.5

        radius = [box_height * 0.4, box_width * 0.25].min
        radius = [radius, 2.0].max

        p1 = Geom::Point3d.new(left + radius, top, 0)
        p2 = Geom::Point3d.new(right - radius, top, 0)
        p3 = Geom::Point3d.new(right, top + radius, 0)
        p4 = Geom::Point3d.new(right, bottom - radius, 0)
        p5 = Geom::Point3d.new(right - radius, bottom, 0)
        p6 = Geom::Point3d.new(left + radius, bottom, 0)
        p7 = Geom::Point3d.new(left, bottom - radius, 0)
        p8 = Geom::Point3d.new(left, top + radius, 0)

        points = [p1, p2, p3, p4, p5, p6, p7, p8]

        view.drawing_color = Sketchup::Color.new(255, 255, 255)
        view.draw2d(GL_POLYGON, points)

        view.drawing_color = Sketchup::Color.new(0, 0, 0)
        view.draw2d(GL_LINE_LOOP, points)

        text_point = Geom::Point3d.new(left + 10, bottom - 16, 0)
        options = { color: Sketchup::Color.new(0, 0, 0) }
        view.draw_text(text_point, text, options)
      end

      def update_world_data
        if @hover_entity.nil?
          @bbox = nil
          @dimensions = nil
          return
        end

        unless @hover_entity.respond_to?(:transformation)
          @bbox = nil
          @dimensions = nil
          return
        end

        world_bbox = @hover_entity.bounds
        @bbox = world_bbox
        local_bbox_no_scale = @hover_entity.definition.bounds
        tr = @hover_entity.transformation
        scale_x = Math.sqrt(tr.to_a[0]**2 + tr.to_a[1]**2 + tr.to_a[2]**2)
        scale_y = Math.sqrt(tr.to_a[4]**2 + tr.to_a[5]**2 + tr.to_a[6]**2)
        scale_z = Math.sqrt(tr.to_a[8]**2 + tr.to_a[9]**2 + tr.to_a[10]**2)
        local_bbox_width = local_bbox_no_scale.width * scale_x
        local_bbox_height = local_bbox_no_scale.height * scale_y
        local_bbox_depth = local_bbox_no_scale.depth * scale_z

        @dimensions = [local_bbox_width, local_bbox_height, local_bbox_depth]
      end
    end

    def self.activate_tool
      Sketchup.active_model.tools.push_tool(HoverDimensionsTool.new)
    end
  end
end

