import Reveal from 'reveal.js';
import 'reveal.js/dist/reveal.css';
import 'reveal.js/dist/theme/black.css';

// Initialize Reveal.js
const deck = new Reveal({
  // Display controls in the bottom right corner
  controls: true,

  // Display a presentation progress bar
  progress: true,

  // Display the page number of the current slide
  slideNumber: true,

  // Add the current slide number to the URL hash
  hash: true,

  // Push each slide change to the browser history
  history: true,

  // Enable keyboard shortcuts for navigation
  keyboard: true,

  // Enable the slide overview mode
  overview: true,

  // Vertical centering of slides
  center: true,

  // Enables touch navigation on devices with touch input
  touch: true,

  // Loop the presentation
  loop: false,

  // Change the presentation direction to be RTL
  rtl: false,

  // Randomizes the order of slides each time the presentation loads
  shuffle: false,

  // Turns fragments on and off globally
  fragments: true,

  // Flags whether to include the current fragment in the URL
  fragmentInURL: true,

  // Flags if the presentation is running in an embedded mode
  embedded: false,

  // Flags if we should show a help overlay when the questionmark key is pressed
  help: true,

  // Flags if speaker notes should be visible to all viewers
  showNotes: false,

  // Global override for autoplaying embedded media (video/audio/iframe)
  autoPlayMedia: null,

  // Number of milliseconds between automatically proceeding to the next slide
  autoSlide: 0,

  // Stop auto-sliding after user input
  autoSlideStoppable: true,

  // Enable slide navigation via mouse wheel
  mouseWheel: false,

  // Hide cursor if inactive
  hideInactiveCursor: true,

  // Time before the cursor is hidden (in ms)
  hideCursorTime: 5000,

  // Hides the address bar on mobile devices
  hideAddressBar: true,

  // Opens links in an iframe preview overlay
  previewLinks: false,

  // Transition style
  transition: 'slide', // none/fade/slide/convex/concave/zoom

  // Transition speed
  transitionSpeed: 'default', // default/fast/slow

  // Transition style for full page slide backgrounds
  backgroundTransition: 'fade', // none/fade/slide/convex/concave/zoom

  // Number of slides away from the current that are visible
  viewDistance: 3,

  // Parallax background image
  parallaxBackgroundImage: '',

  // Parallax background size
  parallaxBackgroundSize: '',

  // Number of pixels to move the parallax background per slide
  parallaxBackgroundHorizontal: null,
  parallaxBackgroundVertical: null,

  // The display mode that will be used to show slides
  display: 'block',

  // PDF export settings
  pdfMaxPagesPerSlide: 1,
  pdfSeparateFragments: true,
  pdfPageHeightOffset: -1,
});

deck.initialize();

// Add custom event listeners
deck.on('slidechanged', (event) => {
  console.log('Slide changed to:', event.indexh);
});

// Add keyboard shortcuts
document.addEventListener('keydown', (event) => {
  // Press 'b' to toggle blackout
  if (event.key === 'b' || event.key === 'B') {
    const slides = document.querySelector('.reveal');
    if (slides) {
      slides.classList.toggle('blackout');
    }
  }
});

// Export for debugging
(window as any).Reveal = deck;

console.log('Presentation initialized successfully!');
