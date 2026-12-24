% source: man/mn_leaflet.Rd md5 abc2accfc92e8f52203804ed3043d6cd
\title{leaflet-ээр интерактив газрын зураг}
\description{
Багцын дурын газрын зураг, эсвэл холбосон өгөгдлийг суурь зурагтай,
хулганаар заахад нэр гардаг, дарахад мэдээлэл харуулдаг интерактив вэб
газрын зураг дээр харуулна.
}
\arguments{
\item{x}{\code{sf} объект; анхдагч нь аймгууд.}

\item{fill}{Будах багана (хашилтгүй эсвэл тэмдэгт мөрөөр), эсвэл нэг өнгө.}

\item{popup}{Цонхонд харуулах бичвэрийн багана (хашилтгүй). Анхдагч цонх
англи, монгол нэр, код, \code{fill} утгыг харуулна.}

\item{lang}{Хулганаар заахад гарах нэрийн хэл: \code{"en"}, \code{"mn"} эсвэл
\code{"mns"}.}

\item{tiles}{\link[leaflet:providers]{leaflet::providers}-оос суурь зураг, жишээ нь
\code{"Esri.WorldGrayCanvas"} (анхдагч; 16-р түвшин хүртэл томруулна) эсвэл
\code{"OpenStreetMap"} (гудамжны түвшинд илүү ойртуулах бол), эсвэл суурь
зураггүй бол \code{NULL}.}

\item{opacity}{Будгийн тунгалаг бус байдал, 0-ээс 1.}

\item{palette}{\code{fill}-ийн өнгөний палитр: палитрын нэр (жишээ нь
\code{"viridis"} эсвэл \code{"RdBu"}), өнгөний вектор, эсвэл
\code{\link[leaflet:colorNumeric]{leaflet::colorNumeric()}} зэрэг \code{leaflet}-ийн
өнгө оноох функц.}

\item{legend_title}{\code{fill}-ийг баганад холбоход гарах тайлбарын гарчиг;
анхдагч цонхонд утгын нэр болж харагдана. Анхдагчаар \code{fill} илэрхийллийг
ашиглана.}
}
\value{
\code{leaflet} htmlwidget.
}
