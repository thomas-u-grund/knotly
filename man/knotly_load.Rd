\name{knotly_load}
\alias{knotly_load}
\title{Open a saved class}
\usage{
knotly_load(file)
}
\arguments{
\item{file}{the file}
}
\value{
the class, closed and without a server: \code{knotly_collect()} and \code{knotly_css()} work on it
}
\description{
While a class runs, what was entered is saved to a file (argument \code{autosave} of \code{knotly_class()}). The
file holds the names and answers, so treat it like your data.
}
