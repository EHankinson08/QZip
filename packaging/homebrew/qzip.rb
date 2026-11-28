# Homebrew formula for the standalone QZip engine (qze). Lives in the tap repo EHankinson08/homebrew-qzip as
# Formula/qzip.rb:  brew install EHankinson08/qzip/qzip
# Regenerate the checksums for a new release with packaging/update_manifests.py.
class Qzip < Formula
  desc "Verified lossless compressor for CSVs, logs, JSON, source trees and SQLite (qze engine)"
  homepage "https://github.com/EHankinson08/QZip"
  version "1.2.0"
  license "GPL-3.0-or-later"

  on_macos do
    on_arm do
      url "https://github.com/EHankinson08/QZip/releases/download/v1.2.0/qze-1.2.0-macos-arm64"
      sha256 "52a61996f160d0c32fe7606cce9a6301976279171e447340428f77caffa8a145"
    end
    on_intel do
      url "https://github.com/EHankinson08/QZip/releases/download/v1.2.0/qze-1.2.0-macos-x86_64"
      sha256 "46973a94c62b5b60c62719f157c77a40389fcf673bb14a563504394e8fb42e29"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/EHankinson08/QZip/releases/download/v1.2.0/qze-1.2.0-linux-arm64"
      sha256 "a02216c73b1adf75864a4576b0c98a5c8a150e8464299080ba275e49119e348e"
    end
    on_intel do
      url "https://github.com/EHankinson08/QZip/releases/download/v1.2.0/qze-1.2.0-linux-x86_64"
      sha256 "65f88a4063a46108cd3d606503bed7f44a309824e5eeb0bf824a2bf1a4a3f378"
    end
  end

  def install
    bin.install Dir["qze-*"].first => "qze"
  end

  test do
    (testpath/"in.csv").write("id,city,amount\n" + (1..5000).map { |i| "#{i},Denver,#{i % 97}.5\n" }.join)
    system bin/"qze", "c", "-2", testpath/"in.csv", testpath/"in.csv.qze"
    system bin/"qze", "d", testpath/"in.csv.qze", testpath/"out.csv"
    assert_equal (testpath/"in.csv").read, (testpath/"out.csv").read
  end
end
