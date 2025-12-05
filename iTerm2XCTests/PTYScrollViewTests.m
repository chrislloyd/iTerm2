//
//  PTYScrollViewTests.m
//  iTerm2XCTests
//
//  Tests for PTYScrollView scroll detection behavior.
//

#import <XCTest/XCTest.h>
#import "PTYScrollView.h"

@interface PTYScrollViewTests : XCTestCase
@end

@implementation PTYScrollViewTests {
    PTYScrollView *_scrollView;
    NSView *_documentView;
}

- (void)setUp {
    [super setUp];

    // Create a scroll view with a fixed visible size
    _scrollView = [[PTYScrollView alloc] initWithFrame:NSMakeRect(0, 0, 200, 100)
                                     hasVerticalScroller:YES];

    // Create a document view larger than the visible area (creates scrollable content)
    _documentView = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 200, 500)];
    [_scrollView setDocumentView:_documentView];

    // Start at bottom (userScroll should be NO)
    [_documentView scrollPoint:NSMakePoint(0, 400)];
    [_scrollView detectUserScroll];
    XCTAssertFalse(_scrollView.ptyVerticalScroller.userScroll,
                   @"Should start with userScroll=NO when at bottom");
}

- (void)tearDown {
    _scrollView = nil;
    _documentView = nil;
    [super tearDown];
}

#pragma mark - Basic scroll detection tests

- (void)testScrollUpFromBottom_setsUserScrollYes {
    // Scroll up (away from bottom)
    [_documentView scrollPoint:NSMakePoint(0, 200)];
    [_scrollView detectUserScroll];

    XCTAssertTrue(_scrollView.ptyVerticalScroller.userScroll,
                  @"Scrolling up from bottom should set userScroll=YES");
}

- (void)testScrollToBottom_setsUserScrollNo {
    // First scroll up
    [_documentView scrollPoint:NSMakePoint(0, 200)];
    [_scrollView detectUserScroll];
    XCTAssertTrue(_scrollView.ptyVerticalScroller.userScroll);

    // Then scroll back to bottom
    [_documentView scrollPoint:NSMakePoint(0, 400)];
    [_scrollView detectUserScroll];

    XCTAssertFalse(_scrollView.ptyVerticalScroller.userScroll,
                   @"Scrolling to bottom should set userScroll=NO");
}

#pragma mark - Document shrink tests (scrollback clear simulation)

- (void)testDocumentShrinks_preservesUserScroll {
    // Scroll up (user is reading history)
    [_documentView scrollPoint:NSMakePoint(0, 200)];
    [_scrollView detectUserScroll];
    XCTAssertTrue(_scrollView.ptyVerticalScroller.userScroll,
                  @"Should have userScroll=YES after scrolling up");

    // Simulate scrollback being cleared: shrink the document
    // This would normally put us "at bottom" since there's less content
    [_documentView setFrameSize:NSMakeSize(200, 100)];

    // Scroll position is now effectively at bottom of smaller document
    [_documentView scrollPoint:NSMakePoint(0, 0)];
    [_scrollView detectUserScroll];

    // Key assertion: userScroll should be preserved even though we're at bottom
    // because the document shrunk (scrollback was cleared)
    XCTAssertTrue(_scrollView.ptyVerticalScroller.userScroll,
                  @"userScroll should be preserved when document shrinks (scrollback cleared)");
}

- (void)testDocumentGrows_allowsUserScrollReset {
    // Scroll up
    [_documentView scrollPoint:NSMakePoint(0, 200)];
    [_scrollView detectUserScroll];
    XCTAssertTrue(_scrollView.ptyVerticalScroller.userScroll);

    // Grow the document (new output added)
    [_documentView setFrameSize:NSMakeSize(200, 600)];

    // Scroll to the new bottom
    [_documentView scrollPoint:NSMakePoint(0, 500)];
    [_scrollView detectUserScroll];

    // userScroll should be reset since document grew and we're at bottom
    XCTAssertFalse(_scrollView.ptyVerticalScroller.userScroll,
                   @"userScroll should be reset when scrolling to bottom of grown document");
}

- (void)testRepeatedScrollbackClears_preservesUserScroll {
    // Scroll up
    [_documentView scrollPoint:NSMakePoint(0, 200)];
    [_scrollView detectUserScroll];
    XCTAssertTrue(_scrollView.ptyVerticalScroller.userScroll);

    // Simulate multiple rapid scrollback clears (like a TUI app redrawing)
    for (int i = 0; i < 5; i++) {
        // Shrink to simulate clear
        [_documentView setFrameSize:NSMakeSize(200, 100)];
        [_documentView scrollPoint:NSMakePoint(0, 0)];
        [_scrollView detectUserScroll];

        // Grow back with new content
        [_documentView setFrameSize:NSMakeSize(200, 150)];
        [_documentView scrollPoint:NSMakePoint(0, 50)];
        [_scrollView detectUserScroll];
    }

    // userScroll should still be preserved through all the shrink/grow cycles
    XCTAssertTrue(_scrollView.ptyVerticalScroller.userScroll,
                  @"userScroll should be preserved through repeated scrollback clears");
}

- (void)testUserScrollsToBottomAfterShrink_resetsUserScroll {
    // Scroll up
    [_documentView scrollPoint:NSMakePoint(0, 200)];
    [_scrollView detectUserScroll];
    XCTAssertTrue(_scrollView.ptyVerticalScroller.userScroll);

    // Document shrinks
    [_documentView setFrameSize:NSMakeSize(200, 100)];
    [_documentView scrollPoint:NSMakePoint(0, 0)];
    [_scrollView detectUserScroll];
    XCTAssertTrue(_scrollView.ptyVerticalScroller.userScroll,
                  @"userScroll preserved after shrink");

    // Document grows again (more output)
    [_documentView setFrameSize:NSMakeSize(200, 300)];

    // User explicitly scrolls to bottom
    [_documentView scrollPoint:NSMakePoint(0, 200)];
    [_scrollView detectUserScroll];

    // Now userScroll should be reset
    XCTAssertFalse(_scrollView.ptyVerticalScroller.userScroll,
                   @"userScroll should reset when user scrolls to bottom after document grows");
}

@end
