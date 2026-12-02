import { Application } from "@hotwired/stimulus"

// Start one Stimulus application for the controllers registered below this entry point.
const application = Application.start()

// Configure Stimulus development experience
application.debug = false
// Make the running application available when inspecting controllers in the browser console.
window.Stimulus   = application

export { application }
