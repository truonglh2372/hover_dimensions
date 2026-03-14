require 'sketchup.rb'
require 'extensions.rb'

module GGDimensionTool
  module HoverDimensions
    unless file_loaded?(__FILE__)
      extension = SketchupExtension.new('GG Hover Dimensions', 'GG_Dimension_Tool/GG_HoverDimensions.rb')
      extension.description = 'Shows object axes and world dimensions on hover.'
      extension.version = '1.0.0'
      extension.creator = 'Truong Le - htr.lee@gmail.com'
      Sketchup.register_extension(extension, true)

      if defined?(UI) && UI.respond_to?(:menu)
        UI.menu('Plugins').add_item('GG Hover Dimensions') { GGDimensionTool::HoverDimensions.activate_tool }
      end

      if defined?(UI)
        icon_path = File.join(File.dirname(__FILE__), 'GG_Dimension_Tool', 'gg_hover_dimensions.png')
        command = UI::Command.new('GG Hover Dimensions') { GGDimensionTool::HoverDimensions.activate_tool }
        command.small_icon = icon_path if File.exist?(icon_path)
        command.large_icon = icon_path if File.exist?(icon_path)
        toolbar = UI::Toolbar.new('GG Hover Dimensions')
        toolbar.add_item(command)
        toolbar.show
      end

      file_loaded(__FILE__)
    end
  end
end

