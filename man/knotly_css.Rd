\name{knotly_css}
\alias{knotly_css}
\title{What students think about the ties among others}
\usage{
knotly_css(cl, threshold = 0.5, done_only = TRUE, anonymous = FALSE)
}
\arguments{
\item{cl}{the object returned by \code{knotly_class(..., css = )}}

\item{threshold}{the consensus network keeps a tie if at least this share of those who judged the pair drew it}

\item{done_only}{only students who pressed "I'm done" (the drawing of the others may be unfinished)}

\item{anonymous}{aliases instead of names}
}
\value{
a list: \code{perceived}, for each student an igraph of the network as they see it (their own ties and
the ties they drew among others); \code{consensus}, an igraph with the edge attributes \code{share} and
\code{judges}; \code{accuracy}, for each student the number of pairs judged among others, and of these the ties
drawn that were reported by those involved (\code{hits}), drawn but not reported (\code{false_alarms}) and
reported but not drawn (\code{misses}), with \code{correct}, the share of pairs judged rightly
}
\description{
For a class started with \code{css}. A pair that a student was asked about and did not draw counts as "no tie",
unless the student marked one of the two as somebody they cannot judge.
}
