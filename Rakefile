# frozen_string_literal: true

require 'bundler/gem_tasks'
require 'rspec/core/rake_task'
require 'rubocop/rake_task'
require 'ruby-gem-release/workflow/ruby_gem'
require 'ruby-gem-release/changelog'

RSpec::Core::RakeTask.new(:spec)
RuboCop::RakeTask.new

desc 'Run the benchmarks. Set BENCH_PROFILE=quick for the short profile.'
task :bench do
  ruby 'bench/bench.rb'
end

desc 'Shrink new demo recordings in place without visible loss, once after recording. Needs ffmpeg and gifsicle.'
task :demos do
  Dir['demos/*/demo.mp4'].each do |mp4|
    frames = `ffprobe -v error -count_frames -show_entries stream=nb_read_frames -of csv=p=0 #{mp4}`.to_i
    abort "Cannot count the frames in #{mp4}." unless frames.positive?

    # Drop exact repeats of the previous frame, but keep the last frame so the video ends at the same time.
    graph = "[0:v]split[a][b];[a]mpdecimate=hi=64:lo=64:frac=0[d];[b]select='eq(n\\,#{frames - 1})'[l];[d][l]interleave"
    out = mp4.sub('.mp4', '.min.mp4')
    sh 'ffmpeg', '-loglevel', 'error', '-y', '-i', mp4, '-filter_complex', graph, '-fps_mode', 'vfr',
       '-c:v', 'libx264', '-preset', 'veryslow', '-tune', 'animation', '-bf', '0', '-crf', '20',
       '-pix_fmt', 'yuv420p', '-movflags', '+faststart', '-an', out
    mv out, mp4
  end
  Dir['demos/*/demo.gif'].each { |gif| sh 'gifsicle', '-b', '-O3', '--lossy=20', gif }
end

# Releases run only through the Release workflow, never from a laptop.
%w[release release:rubygem_push release:source_control_push].each do |name|
  Rake::Task[name].clear
  desc "#{name} is disabled."
  task(name) { abort "#{name} is disabled; releases run through GitHub Actions." }
end

RubyGemRelease::Workflow::RubyGem.new(
  version: RubyGemRelease::Version::RubyConstant.new(path: 'lib/frontrun/version.rb', constant: 'VERSION'),
  changelog: RubyGemRelease::Changelog::Intridea.new
).install_tasks

task default: %i[spec rubocop]
