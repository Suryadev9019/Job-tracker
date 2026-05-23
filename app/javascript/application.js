// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"
import "./libs/chart.js"
import Chartkick from "chartkick"

if (globalThis.Chart && typeof Chartkick?.use === "function") {
  Chartkick.use(globalThis.Chart)
}
