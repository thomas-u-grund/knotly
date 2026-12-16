\name{knotly_release}
\alias{knotly_release}
\alias{knotly_restore}
\title{Release or restore a name in a class with a roster}
\usage{
knotly_release(cl, name, keep = FALSE)

knotly_restore(cl, name)
}
\arguments{
\item{cl}{the object returned by \code{knotly_class()} with a \code{roster}}

\item{name}{the name on the roster}

\item{keep}{keep what was entered under this name (the same person, another phone); otherwise it is set
aside: it is left out of the results but can be restored}
}
\value{
\code{cl}, invisibly
}
\description{
A name can be held by one phone only. Release it when the wrong person took it, or when a student changes phones.
}
